#!/usr/bin/env python3
"""Compila todos los shaders del motor con glslangValidator, como los pide cada placa: GLSL 1.30, 3.30 y ES 3.00.

Uso: python3 tests/revisar_shaders.py
"""
import os
import re
import subprocess
import sys
import tempfile

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'flux3drtx', 'shaders')
ES = ('#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\nprecision highp sampler2DArray;\n'
      'precision highp sampler2DShadow;\n')
VERSIONES = {'130': '#version 130\n#define VIEJO\n', '330': '#version 330\n', '300es': ES}
# los que necesitan algo definido, y los que solo van con OpenGL 3.3 o ES
DEFINES = {'iluminar.frag': [[], ['TRAZADO']], 'componer.frag': [[], ['TRAZADO']]}
SOLO_NUEVOS = ['trazar.frag', 'acumular.frag', 'filtrar.frag']


def leer(nombre, vistos):
    if nombre in vistos:
        return ''
    vistos.append(nombre)
    salida = []
    with open(os.path.join(AQUI, nombre + '.glsl'), encoding='utf-8') as archivo:
        for linea in archivo.read().split('\n'):
            corta = linea.strip()
            if corta.startswith('#incluir '):
                salida.append(leer(corta[9:].strip(), vistos))
            elif corta.startswith('//') or not corta:
                continue
            else:
                salida.append(linea)
    return '\n'.join(salida) + '\n'


mal = 0
cuantos = 0
for archivo in sorted(os.listdir(AQUI)):
    if not archivo.endswith('.vert.glsl') and not archivo.endswith('.frag.glsl'):
        continue
    nombre = archivo[:-5]
    texto = leer(nombre, [])
    if any(ord(letra) > 126 for letra in texto):
        print(nombre + ': tiene signos que no son del inglés')
        mal += 1
    for version, cabeza in VERSIONES.items():
        for defines in DEFINES.get(nombre, [[]]):
            if version == '130' and (nombre in SOLO_NUEVOS or defines):
                continue
            moderno = version != '130'
            cuerpo = re.sub(r'^salida (\d) (\w+);', (r'layout(location = \1) out vec4 \2;' if moderno else r'#define \2 gl_FragData[\1]'), texto, flags=re.M)
            todo = cabeza + ''.join('#define %s\n' % d for d in defines) + cuerpo
            tipo = nombre.split('.')[-1]
            with tempfile.NamedTemporaryFile('w', suffix='.' + tipo, delete=False) as temporal:
                temporal.write(todo)
            r = subprocess.run(['glslangValidator', '-S', tipo, temporal.name], capture_output=True, text=True)
            os.unlink(temporal.name)
            cuantos += 1
            if r.returncode:
                mal += 1
                print('== %s %s %s' % (nombre, version, defines))
                lineas = todo.split('\n')
                for error in re.findall(r'ERROR: \S+:(\d+): (.*)', r.stdout)[:6]:
                    print('  %s\n    > %s' % (error[1], lineas[int(error[0]) - 1].strip()))
print('%d de %d bien' % (cuantos - mal, cuantos))
sys.exit(1 if mal else 0)
