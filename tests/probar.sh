#!/bin/bash
# probar.sh [CARPETA]: prueba los lectores de texturas (hacen falta haxe, node, gcc, python3 con Pillow, numpy y opencv, ImageMagick, astcenc y glslangValidator)
set -e
AQUI=$(cd "$(dirname "$0")/.." && pwd); D=${1:-/tmp/flux3drtx-pruebas}; mkdir -p "$D"; cd "$AQUI"
haxe -cp src -D flux3drtx_web --macro "include('flux3drtx', true, ['flux3drtx.flixel'])" --no-output -js "$D/x.js"
python3 -I tests/revisar_shaders.py
haxe -cp src -cp tests -main PruebaTexturas -js "$D/texturas.js"
gcc -O1 -w tests/leer_gl.c -o "$D/leer" -ldl
python3 -I tests/hacer_muestras.py "$D/muestras"
python3 -I tests/hacer_muestras_gl.py "$D/muestras_gl" "$D/leer"
python3 -I tests/hacer_muestras_pvr.py "$D/muestras_pvr"
malo=0
for m in muestras muestras_gl muestras_pvr; do
	node "$D/texturas.js" "$D/$m" | tee "$D/$m.txt" | grep -v "^bien" || true
	if grep -q "^MAL" "$D/$m.txt"; then malo=1; fi
done
exit $malo
