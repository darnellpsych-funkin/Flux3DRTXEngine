// Dibuja una escena de prueba en Chrome y la guarda en un PNG.
// Con MODELO=archivo.glb, la escena "modelo" lo muestra. Con DIBUJOS=carpeta, la escena "notas" usa esas imágenes (nota0.png... receptor0.png...).
// Uso: node dibujar.js CARPETA_DE_LA_PAGINA SALIDA.png ESCENA CALIDAD [CUADROS] [ANCHO] [ALTO] [TIEMPO] [PASO] [OPCIONES_JSON]
const fs = require('fs');
const http = require('http');
const path = require('path');
const zlib = require('zlib');
const { chromium } = require(process.env.PLAYWRIGHT || 'playwright');

function png(width, height, rgba) {
  const rows = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) rgba.copy(rows, y * (width * 4 + 1) + 1, (height - 1 - y) * width * 4, (height - y) * width * 4);
  const chunk = (type, data) => {
    const out = Buffer.alloc(12 + data.length);
    out.writeUInt32BE(data.length, 0);
    out.write(type, 4, 'latin1');
    data.copy(out, 8);
    out.writeUInt32BE(zlib.crc32(out.subarray(4, 8 + data.length)), 8 + data.length);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(width, 0);
  head.writeUInt32BE(height, 4);
  head.set([8, 6, 0, 0, 0], 8);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(rows, { level: 6 })), chunk('IEND', Buffer.alloc(0))]);
}

(async () => {
  const [folder, out, scene, quality, frames, width, height, time, step, options] = process.argv.slice(2);
  const server = http.createServer((q, r) => {
    const name = path.basename(decodeURIComponent(q.url.split('?')[0]));
    const file = q.url.startsWith('/modelos/') ? path.join(path.dirname(process.env.MODELO), name) : path.join(folder, name || 'index.html');
    if (!fs.existsSync(file)) { r.writeHead(404); return r.end(); }
    r.writeHead(200, { 'content-type': file.endsWith('.js') ? 'text/javascript' : 'text/html' });
    r.end(fs.readFileSync(file));
  }).listen(0, '127.0.0.1');
  const browser = await chromium.launch({
    executablePath: process.env.CHROME || '/usr/bin/google-chrome', headless: true,
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist',
      '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run', '--disable-default-apps'],
  });
  const page = await browser.newPage();
  page.on('console', m => { if (!/GPU stall|404/.test(m.text())) console.log('[' + m.type() + '] ' + m.text()); });
  page.on('pageerror', e => console.log('[ERROR] ' + e.message + '\n' + (e.stack || '').split('\n').slice(0, 8).join('\n')));
  await page.goto('http://127.0.0.1:' + server.address().port + '/index.html');
  await page.waitForFunction(() => document.title === 'listo', null, { timeout: 60000 });
  const w = +(width || 640), h = +(height || 360);
  if (process.env.MODELO) await page.evaluate(a => window.cargar(...a), [path.basename(process.env.MODELO), fs.readdirSync(path.dirname(process.env.MODELO))]);
  if (process.env.DIBUJOS) for (const file of fs.readdirSync(process.env.DIBUJOS).filter(f => f.endsWith('.png'))) {
    await page.evaluate(a => window.dibujo(a[0], Uint8Array.from(atob(a[1]), c => c.charCodeAt(0)).buffer), [file.slice(0, -4), fs.readFileSync(path.join(process.env.DIBUJOS, file)).toString('base64')]);
  }
  const r = await page.evaluate(a => window.dibujar(...a), [scene, quality, +(frames || 1), w, h, +(time || 0), +(step || 0), options ? JSON.parse(options) : null]);
  if (r) {
    fs.writeFileSync(out, png(w, h, Buffer.from(r.imagen, 'base64')));
    delete r.imagen;
    console.log(path.basename(out), JSON.stringify(r));
  }
  await browser.close();
  server.close();
})();
