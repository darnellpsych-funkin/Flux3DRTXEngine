# Flux3DRTXEngine

> fluxengien ya llego a un nivel alto de querer ser el mejor engine pero bueno aqui otro repo esta vez para texturas y muchas cosas que
> posiblemente usaras para tu engine dame los creditos by joaquinalonso

Un motor 3D para engines de **Friday Night Funkin'** (los hechos con HaxeFlixel: Psych, P-Slice, V-Slice, Codename, Flux...). Es una librería:
se agrega a un engine y sus mods pueden usarla.

**Está en construcción.** Esto es lo que hay y lo que falta:

| Parte | Estado |
|---|---|
| Texturas: ASTC, DDS, KTX, PVR, TGA, PSD, HDR... | Lista |
| Escenas 3D con luces, sombras y reflejos, y rayos calculados en el shader | Falta |
| Notas en 3D y modcharts | Falta |
| Funciones para los scripts de los mods | Falta |

## Texturas

```haxe
import flux3drtx.texture.RtxTextures;

var imagen = RtxTextures.read(bytes, 'pared.dds'); // null si no se puede leer
imagen.width; imagen.height;
imagen.pixels;   // RGBA, 8 bits por color, de arriba para abajo
imagen.floats;   // los colores con decimales, si es HDR
imagen.mipmaps;  // las versiones más chicas que traía el archivo
imagen.faces;    // los seis lados, si es un cielo en cubo
imagen.blocks;   // los datos comprimidos como estaban, para mandarlos derecho a la placa de video
```

El formato se reconoce por lo que tiene adentro el archivo. No hace falta ninguna otra librería, y anda en todas las plataformas.

| Archivo | Qué se lee |
|---|---|
| `.dds` | BC1 a BC7 (DXT1, DXT3, DXT5, ATI1, ATI2, BC6H para HDR y BC7), sin comprimir, con decimales, con paleta, ASTC, mipmaps y cubos |
| `.astc` | Todos los tamaños de bloque, de 4x4 a 12x12 (los colores HDR de ASTC no: quedan en violeta) |
| `.ktx`, `.ktx2` | ETC1, ETC2, EAC, ASTC, BC, PVRTC y sin comprimir. En `.ktx2` también con zlib; con Zstandard o Basis todavía no |
| `.pvr` | PVRTC de 2 y 4 bits, y los demás formatos de la versión 3 |
| `.pkm` | ETC1, ETC2 y EAC |
| `.vtf` | Las texturas de Source (Garry's Mod, Half-Life 2) |
| `.hdr`, `.pfm` | Imágenes HDR |
| `.tga`, `.bmp`, `.qoi`, `.psd`, `.gif`, `.ico`, `.cur`, `.tif`, `.pcx`, `.ppm`, `.pgm`, `.pbm`, `.pam`, `.sgi` | De un `.psd` se lee la imagen entera, y de un `.gif` el primer cuadro |

Los `.png` y `.jpg` los lee el juego, como siempre.

### Cómo se probó

`tests/probar.sh` hace 95 imágenes y compara cada una con lo que ve otro programa: Pillow e ImageMagick (las de siempre y BC1 a BC7), astcenc
(ASTC) y Mesa (ETC). BC1 a BC7, ETC y ASTC van también con bloques al azar, que pasan por todas las formas posibles. De PVRTC no había otro
programa para comparar: se comprueba que una imagen comprimida acá se parezca a la original. Los `.vtf` y los `.pvr` con otros formatos no
tienen prueba.

## Licencia y créditos

[Eclipse Public License 2.0](LICENSE). Si lo usas en tu engine, dale los créditos a **joaquinalonso** (darnellpsych-funkin).

El código está escrito desde cero con IA (Claude), a pedido de joaquinalonso, siguiendo la documentación pública de cada formato (Khronos,
Microsoft, Arm e Imagination).
