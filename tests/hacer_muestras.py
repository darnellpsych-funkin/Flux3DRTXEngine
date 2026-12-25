"""hacer_muestras.py CARPETA: hace imágenes de prueba en todos los formatos, y lo que tiene que salir al leerlas.

Usa Pillow, ImageMagick (convert) y astcenc, que son los que se toman como referencia. Los bloques BC1 a BC7 van con datos al azar: así
pasan por todas las formas que puede tener un bloque.
"""
import io, json, os, random, struct, subprocess, sys
import numpy as np
from PIL import Image

D = sys.argv[1]
os.makedirs(D, exist_ok=True)
random.seed(7)
np.random.seed(7)
lista = []


def esperado(nombre, imagen, tolerancia=0, **mas):
    imagen = imagen.convert('RGBA')
    open(D + '/' + nombre + '.rgba', 'wb').write(imagen.tobytes())
    lista.append(dict(archivo=nombre, ancho=imagen.width, alto=imagen.height, tolerancia=tolerancia, **mas))


def imagen(w, h, alfa=True):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    r = 127 + 120 * np.sin(x / 7) * np.cos(y / 9)
    g = x * 255 / max(1, w - 1)
    b = y * 255 / max(1, h - 1)
    a = np.clip(300 - np.hypot(x - w / 2, y - h / 2) * 9, 0, 255) if alfa else np.full((h, w), 255.)
    p = np.stack([r, g, b, a], 2) + np.random.randint(-6, 7, (h, w, 4)) * np.array([1, 1, 1, 0])
    return Image.fromarray(np.clip(p, 0, 255).astype(np.uint8), 'RGBA')


base = imagen(67, 45)
opaca = imagen(67, 45, False)
opaca.save(D + '/opaca.png')
base.save(D + '/base.png')


def convertir(nombre, desde, *opciones, tolerancia=0, contra=None, tipo=''):
    subprocess.run(['convert', D + '/' + desde, *opciones, tipo + D + '/' + nombre], check=True)
    esperado(nombre, contra if contra is not None else Image.open(D + '/' + desde), tolerancia)


# ---- bloques de PC con datos al azar
def dds(nombre, w, h, datos, fourcc=None, dxgi=None):
    cab = b'DDS ' + struct.pack('<7I', 124, 0x81007, h, w, len(datos), 0, 0) + b'\0' * 44
    cab += struct.pack('<2I4s5I', 32, 4, b'DX10' if dxgi else fourcc, 0, 0, 0, 0, 0) + struct.pack('<5I', 0x1000, 0, 0, 0, 0)
    if dxgi: cab += struct.pack('<5I', dxgi, 3, 0, 1, 0)
    open(D + '/' + nombre, 'wb').write(cab + datos)


for nombre, bloque, clase in (('bc1', 8, dict(fourcc=b'DXT1')), ('bc2', 16, dict(fourcc=b'DXT3')), ('bc3', 16, dict(fourcc=b'DXT5')),
                              ('bc7', 16, dict(dxgi=98)), ('bc6h', 16, dict(dxgi=95))):
    w, h = 256, 128
    datos = bytearray(random.randbytes(w * h // 16 * bloque))
    if nombre == 'bc7':
        for i in range(0, len(datos), 16):  # la misma cantidad de cada una de sus ocho formas
            m = (i // 16) % 8
            datos[i] = ((datos[i] << (m + 1)) | (1 << m)) & 255
    if nombre == 'bc6h':
        formas = [0, 1, 2, 6, 10, 14, 18, 22, 26, 30, 3, 7, 11, 15]
        for i in range(0, len(datos), 16):
            m = formas[(i // 16) % 14]
            datos[i] = (datos[i] & 0xFC) | m if m < 2 else (datos[i] & 0xE0) | m
    dds(nombre + '.dds', w, h, bytes(datos), **clase)
    r = Image.open(D + '/' + nombre + '.dds')
    r.load()
    if nombre == 'bc6h': esperado(nombre + '.dds', r, 1, hdr=True)
    else: esperado(nombre + '.dds', r, 0)

# BC4 y BC5: Pillow los da en un canal y en tres
datos = random.randbytes(64 * 64 // 16 * 8)
dds('bc4.dds', 64, 64, datos, fourcc=b'ATI1')
r = Image.open(D + '/bc4.dds'); r.load(); esperado('bc4.dds', r.convert('L').convert('RGB'))
datos = random.randbytes(64 * 64 // 16 * 16)
dds('bc5.dds', 64, 64, datos, fourcc=b'ATI2')
r = Image.open(D + '/bc5.dds'); r.load(); esperado('bc5.dds', r.convert('RGB'), 0, canales=2)

# con las herramientas de siempre, y tamaños que no son múltiplos de 4
convertir('im_dxt1.dds', 'opaca.png', '-define', 'dds:compression=dxt1', '-define', 'dds:mipmaps=3', tolerancia=40)
convertir('im_dxt5.dds', 'base.png', '-define', 'dds:compression=dxt5', tolerancia=40)
convertir('im_sin.dds', 'base.png', '-define', 'dds:compression=none')

# ---- ASTC con el programa de Arm, en todos los tamaños
grande = imagen(97, 83)
grande.save(D + '/grande.png')
for t in '4x4 5x4 5x5 6x5 6x6 8x5 8x6 8x8 10x5 10x6 10x8 10x10 12x10 12x12'.split():
    for perfil in ('-medium', '-fastest'):
        n = 'astc_%s%s.astc' % (t, perfil[:2])
        subprocess.run(['astcenc', '-cs', D + '/grande.png', D + '/' + n, t, perfil, '-silent'], check=True)
        subprocess.run(['astcenc', '-ds', D + '/' + n, D + '/' + n + '.png', '-silent'], check=True)
        esperado(n, Image.open(D + '/' + n + '.png'), 1)
# y con bloques al azar, que pasan por formas que un programa casi no usa (los que no valen quedan violetas)
for t in ('4x4', '6x6', '8x8', '12x12'):
    a, b = map(int, t.split('x'))
    w, h = a * 24, b * 24
    n = 'astc_azar_%s.astc' % t
    open(D + '/' + n, 'wb').write(struct.pack('<I3B', 0x5CA1AB13, a, b, 1) + struct.pack('<I', w)[:3] + struct.pack('<I', h)[:3] + b'\1\0\0' + random.randbytes(24 * 24 * 16))
    subprocess.run(['astcenc', '-ds', D + '/' + n, D + '/' + n + '.png', '-silent'], check=True)
    esperado(n, Image.open(D + '/' + n + '.png'), 1)

# ---- las de siempre
base.save(D + '/pil.tga'); esperado('pil.tga', base)
base.save(D + '/pil_rle.tga', compression='tga_rle'); esperado('pil_rle.tga', base)
opaca.convert('RGB').save(D + '/rgb.tga'); esperado('rgb.tga', opaca)
gris = opaca.convert('L'); gris.save(D + '/gris.tga'); esperado('gris.tga', gris)
pal = opaca.convert('RGB').quantize(60); pal.save(D + '/paleta.tga'); esperado('paleta.tga', pal.convert('RGB'))
opaca.convert('RGB').save(D + '/rgb.bmp'); esperado('rgb.bmp', opaca)
pal.save(D + '/paleta.bmp'); esperado('paleta.bmp', pal.convert('RGB'))
opaca.convert('1').save(D + '/uno.bmp'); esperado('uno.bmp', opaca.convert('1'))
convertir('alfa.bmp', 'base.png')
pal.save(D + '/pal.png')
convertir('rle8.bmp', 'pal.png', '-compress', 'RLE', tipo='BMP3:', contra=pal.convert('RGB'))
base.save(D + '/pil.qoi'); esperado('pil.qoi', base)
opaca.convert('RGB').save(D + '/rgb.qoi'); esperado('rgb.qoi', opaca)
opaca.convert('RGB').save(D + '/rgb.pcx'); esperado('rgb.pcx', opaca)
pal.save(D + '/paleta.pcx'); esperado('paleta.pcx', pal.convert('RGB'))
opaca.convert('1').save(D + '/uno.pcx'); esperado('uno.pcx', opaca.convert('1'))
opaca.convert('RGB').save(D + '/rgb.ppm'); esperado('rgb.ppm', opaca)
gris.save(D + '/gris.pgm'); esperado('gris.pgm', gris)
opaca.convert('1').save(D + '/uno.pbm'); esperado('uno.pbm', opaca.convert('1'))
convertir('texto.ppm', 'opaca.png', '-compress', 'none')
convertir('alfa.pam', 'base.png', '-depth', '8')
opaca.convert('RGB').save(D + '/rgb.sgi'); esperado('rgb.sgi', opaca)
base.save(D + '/alfa.sgi'); esperado('alfa.sgi', base)
convertir('rle.sgi', 'base.png', '-compress', 'RLE')
for c in ('raw', 'tiff_lzw', 'packbits', 'tiff_adobe_deflate', 'tiff_deflate'):
    base.save(D + '/%s.tif' % c, compression=c); esperado('%s.tif' % c, base)
opaca.convert('RGB').save(D + '/pred.tif', compression='tiff_lzw', tiffinfo={317: 2}); esperado('pred.tif', opaca)
gris.save(D + '/gris.tif'); esperado('gris.tif', gris)
pal.save(D + '/paleta.tif'); esperado('paleta.tif', pal.convert('RGB'))
convertir('alreves.tif', 'base.png', '-endian', 'MSB', '-compress', 'LZW')
convertir('baldosas.tif', 'base.png', '-define', 'tiff:tile-geometry=32x32', '-compress', 'Zip')
pal.save(D + '/pil.gif'); esperado('pil.gif', pal.convert('RGB'))
pal.save(D + '/entrelazado.gif', interlace=1); esperado('entrelazado.gif', pal.convert('RGB'))
t = base.convert('RGBA').quantize(80, method=Image.Quantize.FASTOCTREE)
convertir('capas.psd', 'base.png', tolerancia=1)
convertir('sin_alfa.psd', 'opaca.png', '-compress', 'none')
convertir('rle.psd', 'opaca.png', '-compress', 'RLE')
ic = base.resize((48, 48)); ic.save(D + '/pil.ico', sizes=[(48, 48), (16, 16)], bitmap_format='bmp'); esperado('pil.ico', ic)

# ---- HDR: se comparan los números con decimales
f = np.exp(np.random.rand(31, 40, 3) * 6 - 3).astype(np.float32)
import cv2
cv2.imwrite(D + '/cv.hdr', f[:, :, ::-1])
g = cv2.imread(D + '/cv.hdr', cv2.IMREAD_UNCHANGED)[:, :, ::-1]
open(D + '/cv.hdr.floats', 'wb').write(np.concatenate([g, np.ones((31, 40, 1), np.float32)], 2).astype('<f4').tobytes())
lista.append(dict(archivo='cv.hdr', ancho=40, alto=31, decimales=True, tolerancia=0.004))
open(D + '/raw.pfm', 'wb').write(b'PF\n40 31\n-1.0\n' + f[::-1].astype('<f4').tobytes())
open(D + '/raw.pfm.floats', 'wb').write(np.concatenate([f, np.ones((31, 40, 1), np.float32)], 2).astype('<f4').tobytes())
lista.append(dict(archivo='raw.pfm', ancho=40, alto=31, decimales=True, tolerancia=0))

# ---- KTX y KTX2 armados a mano con los mismos bloques
def bloques(archivo, desde): return open(D + '/' + archivo, 'rb').read()[desde:]
def ktx(nombre, w, h, internal, niveles):
    c = b'\xabKTX 11\xbb\r\n\x1a\n' + struct.pack('<13I', 0x04030201, 0, 1, 0, internal, 0x1908, w, h, 0, 0, 1, len(niveles), 0)
    for n in niveles: c += struct.pack('<I', len(n)) + n
    open(D + '/' + nombre, 'wb').write(c)
def ktx2(nombre, w, h, formato, datos, zlib=False):
    import zlib as z
    crudo = z.compress(datos) if zlib else datos
    c = b'\xabKTX 20\xbb\r\n\x1a\n' + struct.pack('<9I', formato, 1, w, h, 0, 0, 1, 1, 3 if zlib else 0) + struct.pack('<4I2Q', 0, 0, 0, 0, 0, 0)
    c += struct.pack('<3Q', 104, len(crudo), len(datos)) + crudo
    open(D + '/' + nombre, 'wb').write(c)
def igual(nombre, otro):
    o = next(x for x in lista if x['archivo'] == otro)
    esperado(nombre, Image.frombytes('RGBA', (o['ancho'], o['alto']), open(D + '/' + otro + '.rgba', 'rb').read()), o['tolerancia'])
ktx('bc7.ktx', 256, 128, 0x8E8C, [bloques('bc7.dds', 148)]); igual('bc7.ktx', 'bc7.dds')
ktx('astc.ktx', 97, 83, 0x93B4, [bloques('astc_6x6-m.astc', 16)]); igual('astc.ktx', 'astc_6x6-m.astc')
ktx2('bc7.ktx2', 256, 128, 145, bloques('bc7.dds', 148)); igual('bc7.ktx2', 'bc7.dds')
ktx2('astc_z.ktx2', 97, 83, 157 + 7 * 2, bloques('astc_8x8-m.astc', 16), True); igual('astc_z.ktx2', 'astc_8x8-m.astc')

json.dump(lista, open(D + '/lista.json', 'w'))
print(len(lista), 'muestras')
