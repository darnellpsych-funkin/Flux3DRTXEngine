"""hacer_muestras_pvr.py CARPETA: comprime una imagen en PVRTC con un compresor muy simple, para ver que al leerla se parezca.

(No hay a mano otro programa que lea PVRTC para comparar: con esto se nota si algo quedó corrido, dado vuelta o con otro color.)
"""
import json, os, struct, sys
import numpy as np
from PIL import Image

D = sys.argv[1]
os.makedirs(D, exist_ok=True)
lista = []


def zigzag(x, y, n):
    r = 0
    for b in range(16):
        r |= ((y >> b) & 1) << (2 * b) | ((x >> b) & 1) << (2 * b + 1)
    return r


for dos in (False, True):
    N = 128
    y, x = np.mgrid[0:N, 0:N].astype(float)
    im = np.stack([127 + 100 * np.sin(x / 21), 127 + 100 * np.cos(y / 17), x * 200 / N + 20], 2)
    im[40:70, 30:90] = [230, 40, 60]
    W = 8 if dos else 4
    bx, by = N // W, N // 4
    # los dos colores de cada bloque: el más oscuro y el más claro de sus alrededores
    luz = im.sum(2)
    A = np.zeros((by, bx, 3)); B = np.zeros((by, bx, 3))
    for j in range(by):
        for i in range(bx):
            ys = np.clip(np.arange(j * 4 - 1, j * 4 + 5), 0, N - 1); xs = np.clip(np.arange(i * W - 1, i * W + W + 1), 0, N - 1)
            z = im[np.ix_(ys, xs)].reshape(-1, 3); l = z.sum(1)
            A[j, i], B[j, i] = z[l.argmin()], z[l.argmax()]
    qa = np.stack([np.round(A[..., 0] * 31 / 255), np.round(A[..., 1] * 31 / 255), np.round(A[..., 2] * 15 / 255)], 2).astype(int)
    qb = np.round(B * 31 / 255).astype(int)
    a5 = np.stack([qa[..., 0], qa[..., 1], qa[..., 2] * 2 + (qa[..., 2] >> 3)], 2).astype(float) * 255 / 31
    b5 = qb.astype(float) * 255 / 31

    def interpolar(c):
        fx = (np.arange(N) - W / 2) / W; fy = (np.arange(N) - 2) / 4
        x0 = np.floor(fx).astype(int); y0 = np.floor(fy).astype(int); u = (fx - x0)[None, :, None]; v = (fy - y0)[:, None, None]
        g = lambda j, i: c[np.ix_(j % by, i % bx)]
        return (g(y0, x0) * (1 - u) + g(y0, x0 + 1) * u) * (1 - v) + (g(y0 + 1, x0) * (1 - u) + g(y0 + 1, x0 + 1) * u) * v
    ia, ib = interpolar(a5), interpolar(b5)
    pesos = [0, 1] if dos else [0, 3 / 8, 5 / 8, 1]
    err = np.stack([((ia * (1 - p) + ib * p - im) ** 2).sum(2) for p in pesos], 2)
    m = err.argmin(2)
    datos = bytearray(bx * by * 8)
    for j in range(by):
        for i in range(bx):
            bits = 0
            for yy in range(4):
                for xx in range(W): bits |= int(m[j * 4 + yy, i * W + xx]) << ((yy * W + xx) * (1 if dos else 2))
            col = 0x80008000 | qa[j, i, 0] << 10 | qa[j, i, 1] << 5 | qa[j, i, 2] << 1 | int(qb[j, i, 0]) << 26 | int(qb[j, i, 1]) << 21 | int(qb[j, i, 2]) << 16
            # (los bloques van en zigzag; si no es cuadrado, los bits que sobran van arriba)
            chico = min(bx, by); k = int(np.log2(chico)); z = zigzag(i & (chico - 1), j & (chico - 1), k) | ((max(i, j) if bx == by else (i if bx > by else j)) >> k) << (2 * k)
            struct.pack_into('<II', datos, z * 8, bits, col & 0xFFFFFFFF)
    n = 'dos.pvr' if dos else 'cuatro.pvr'
    open(D + '/' + n, 'wb').write(struct.pack('<13I', 0x03525650, 0, 1 if dos else 3, 0, 0, 0, N, N, 1, 1, 1, 1, 0) + datos)
    open(D + '/' + n + '.rgba', 'wb').write(np.concatenate([np.clip(im, 0, 255), np.full((N, N, 1), 255.)], 2).astype(np.uint8).tobytes())
    lista.append(dict(archivo=n, ancho=N, alto=N, parecido=26 if dos else 31))
json.dump(lista, open(D + '/lista.json', 'w'))
