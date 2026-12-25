#!/bin/sh
# Compila la página de prueba en la carpeta que se le diga.
set -e
aqui=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"
haxe -cp "$aqui/../../src" -cp "$aqui" -main Pagina -D flux3drtx_web $DEFINES -D js-es=6 -js "$1/pagina.js"
cp "$aqui/index.html" "$1/"
