"""hacer_muestras_gl.py CARPETA LEER: las texturas de celular (ETC1, ETC2, EAC) con datos al azar, y lo que ve OpenGL (Mesa) en cada una.

LEER es `leer_gl.c` compilado: gcc tests/leer_gl.c -o leer -ldl
"""
import json, os, random, struct, subprocess, sys

D, LEER = sys.argv[1:]
os.makedirs(D, exist_ok=True)
random.seed(11)
lista = []
W, H = 256, 256


def ktx(nombre, internal, datos):
    c = b'\xabKTX 11\xbb\r\n\x1a\n' + struct.pack('<13I', 0x04030201, 0, 1, 0, internal, 0x1908, W, H, 0, 0, 1, 1, 0)
    open(D + '/' + nombre, 'wb').write(c + struct.pack('<I', len(datos)) + datos)


for nombre, codigo, bloque, mas in (('etc1', 0x8D64, 8, {}), ('etc2_rgb', 0x9274, 8, {}), ('etc2_a1', 0x9276, 8, {}), ('etc2_rgba', 0x9278, 16, {}),
                                    ('eac_r11', 0x9270, 8, dict(canales=1)), ('eac_rg11', 0x9272, 16, dict(canales=2))):
    datos = bytearray(random.randbytes(W * H // 16 * bloque))
    if nombre == 'etc1':  # (en ETC1 un color que se pasa no vale)
        for i in range(0, len(datos), 8):
            for k in range(3):
                while not 0 <= (datos[i + k] >> 3) + ((datos[i + k] & 7) - (8 if datos[i + k] & 4 else 0)) <= 31: datos[i + k] = random.randrange(256)
    ktx(nombre + '.ktx', codigo, bytes(datos))
    open(D + '/datos.bin', 'wb').write(datos)
    r = subprocess.run([LEER, hex(codigo), str(W), str(H), D + '/datos.bin', D + '/' + nombre + '.ktx.rgba'], capture_output=True, text=True, env=dict(os.environ, LIBGL_ALWAYS_SOFTWARE='1'))
    if 'error' in r.stdout: print(nombre, r.stdout); continue
    lista.append(dict(archivo=nombre + '.ktx', ancho=W, alto=H, tolerancia=1 if 'eac' in nombre else 0, **mas))
json.dump(lista, open(D + '/lista.json', 'w'))
print(len(lista), 'muestras')
