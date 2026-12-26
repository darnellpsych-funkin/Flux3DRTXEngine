# Flux3DRTXEngine

> fluxengien ya llego a un nivel alto de querer ser el mejor engine pero bueno aqui otro repo esta vez para texturas y muchas cosas que
> posiblemente usaras para tu engine dame los creditos by joaquinalonso

Un motor 3D para engines de **Friday Night Funkin'** (los hechos con HaxeFlixel: Psych, P-Slice, V-Slice, Codename, Flux...). Es una librería:
se agrega a un engine y sus mods pueden usarla.

![Un cuarto con la luz calculada con rayos](docs/cuarto.jpg)

![Un escenario con flechas de neón, piso mojado y personajes en 2D](docs/escenario.jpg)

| Parte | Estado |
|---|---|
| Escenas 3D: luces, sombras, reflejos, niebla, resplandor y rayos calculados en el shader | Lista |
| Modelos: glTF, OBJ, STL, PLY y MD2, con huesos y animaciones | Lista |
| Texturas: ASTC, DDS, KTX, PVR, TGA, PSD, HDR... | Lista |
| Funciones para los scripts de los mods | Lista |
| Las notas de la canción en 3D | Lista |
| Modcharts en 3D | Los de FunkinModchart y Modcharting Tools, listos. Los de otras librerías, faltan |

## Las calidades

| Calidad | Qué hace | Qué necesita |
|---|---|---|
| `low` | Dibuja más chico, con las sombras del sol y el reflejo del piso | OpenGL 3.0, OpenGL ES 3.0 o WebGL 2: casi cualquier placa |
| `medium` | Lo mismo con más detalle, y el resplandor de lo que brilla | Lo mismo |
| `high` | También reflejos con lo que se ve en la pantalla, y rincones más oscuros | Lo mismo, con una placa mejor |
| `rtx` | La luz rebota, los reflejos ven todo (también lo que está afuera de la pantalla) y las sombras son suaves, también las de las lámparas | OpenGL 3.3 y una placa potente |
| `ultra` | Igual, con un rayo de cada clase por cada punto de la imagen | Lo mismo, más potente |

Los rayos se calculan en un shader común, así que **no hace falta una placa RTX**. Tampoco se usan sus núcleos especiales, porque los engines
de FNF dibujan con OpenGL y esos núcleos solo andan con DirectX 12 o Vulkan. Con `auto`, elige `high`, `medium` en una placa vieja o `low` en
un celular. Si la placa no puede con los rayos, `rtx` se ve sin ellos.

## En un script

Las funciones se llaman igual en todos los lenguajes del engine. En Lua:

```lua
function onCreatePost()
	if not makeRTXScene('escena') then return end      -- esta placa no puede: queda el escenario de siempre
	setRTXSky('escena', '05060F', '1A1030', '050508')  -- arriba, horizonte y abajo (o una imagen panorámica)
	setRTXSun('escena', 'FFE0B0', 1.5, 40, -30)        -- color, fuerza, altura y de qué lado viene

	makeRTXShape('piso', 'escena', 'floor', 40, 40, nil, '4A5264')
	setRTXMaterial('piso', {roughness = 0.1})          -- 0 es un espejo y 1, tiza
	setRTXMirror('escena', 0)                          -- el piso refleja aunque no haya rayos

	makeRTXModel('casa', 'escena', 'casa', 0, 0, -4)   -- models/casa.glb
	addRTXLight('farol', 'escena', 'point', 'FF9040', 6, 2, 2, -1)

	followRTXCamera('escena', 700, 850)                -- copia la cámara del juego: el punto donde pisan los personajes
	reflectRTXSprite('reflejo', 'escena', 'boyfriend') -- BF hace sombra y se refleja en el piso
	addRTXScene('escena', false)                       -- atrás de los personajes
end
```

Cada cosa queda como variable con su nombre, así que también sirven las funciones de siempre del engine: `setProperty('casa.angleY', 45)`,
`doTweenX('t', 'casa', 3, 1)`... En los demás lenguajes las funciones devuelven el objeto. Las medidas son metros, `y` es para arriba, la cámara
mira para el lado de las `z` negativas y los ángulos van en grados.

| Función | Para qué |
|---|---|
| `makeRTXScene(nombre, calidad, ancho, alto)` | Crea la escena. Sin calidad, usa la que eligió el jugador |
| `addRTXScene(escena, adelante)` | La agrega al juego |
| `setRTXQuality(escena, calidad)`, `getRTXInfo()`, `canTraceRTX()` | La calidad, qué placa hay y si puede con los rayos |
| `setRTXCamera(escena, x, y, z, ánguloX, ánguloY, ánguloZ, fov)`, `setRTXCameraTarget(escena, x, y, z)` | La cámara |
| `followRTXCamera(escena, x, y, píxelesPorMetro, distancia, altura)` | Copia la cámara del juego. Sin `x`, deja de copiarla |
| `setRTXSun(escena, color, fuerza, altura, lado, suavidad, sombra)` | El sol. Con fuerza 0 es de noche |
| `setRTXSky(escena, arriba, horizonte, abajo, fuerza)` | El cielo: colores o una imagen. Sin nada, la escena queda transparente |
| `setRTXAmbient(escena, color, fuerza)`, `setRTXFog(escena, color, desde, hasta, cuánta)` | Una luz pareja, y la niebla |
| `setRTXMirror(escena, altura, ondas)` | Un piso que refleja sin rayos (agua, un piso mojado) |
| `setRTXLook(escena, {opciones})` | El arreglo final: `exposure`, `glow`, `glowFrom`, `saturation`, `contrast`, `tint`, `vignette`, `grain`, `keepColors` |
| `makeRTXModel(nombre, escena, archivo, x, y, z, tamaño)` | Un modelo de la carpeta `models/` |
| `makeRTXShape(nombre, escena, forma, ancho, alto, largo, color o imagen, repetir)` | `box`, `floor`, `wall`, `sphere`, `cylinder`, `cone`, `torus` o `arrow` |
| `makeRTXSprite(nombre, escena, sprite, altura, x, y, z, conLuz)` | Un sprite del juego parado adentro de la escena |
| `reflectRTXSprite(nombre, escena, sprite, profundidad)` | Un personaje que el juego dibuja adelante: acá hace sombra y se refleja |
| `addRTXLight(nombre, escena, 'point' o 'spot', color, fuerza, x, y, z, alcance, sombra)` | Una lámpara (hasta 16; sus sombras son con rayos, hasta 3) |
| `makeRTXGroup(nombre, escena, x, y, z)` | Un grupo: lo que se crea con su nombre en vez del de la escena se mueve con él |
| `setRTXPosition`, `setRTXAngle`, `setRTXScale` `(objeto, x, y, z)` | El lugar, el ángulo y el tamaño |
| `setRTXMaterial(objeto, {opciones}, parte)` | `color`, `alpha`, `texture`, `roughness`, `metal`, `light`, `lightColor`, `lightMap`, `normalMap`, `surfaceMap`, `flat`, `blend`, `alphaCut`, `doubleSided`, `repeat`... |
| `getRTXParts(modelo)`, `getRTXPart(nombre, modelo, parte)` | Las partes de un modelo, para mover una sola |
| `playRTXAnimation(modelo, animación, repetir, velocidad, mezcla)`, `stopRTXAnimation`, `getRTXAnimations` | Las animaciones |
| `setRTXMorph(modelo, forma, cuánto)` | Las formas de la cara o del cuerpo (`shape keys` de Blender) |
| `removeRTXObject(objeto)` | Lo saca de la escena |

## Las notas en 3D

![Notas en 3D: a la izquierda, movidas por un modchart](docs/notas.jpg)

```lua
function onCreatePost()
	makeRTXNotes('notas', {style = 'arrows'})
end
```

Las dibuja en el lugar de las de siempre. El juego las sigue moviendo igual, así que las teclas, los puntos, las notas especiales y los scripts
no cambian. Los receptores se hunden al apretarlos y alumbran al acertar, y salen chispas en vez de los `splashes`.

| Opción | Para qué |
|---|---|
| `style` | `'arrows'`: flechas en 3D. `'skin'`: los dibujos de las notas (de la skin del jugador o del mod), recortados en 3D. `'model'`: modelos tuyos |
| `model`, `receptorModel` | Los modelos, de la carpeta `models/`. Tienen que apuntar para arriba. Se pintan con el color de cada nota, salvo con `tint = false` |
| `quality` | `low`, `medium` o `high`. Sin nada, la que eligió el jugador |
| `thickness` | Cuán gruesas son. 1 es lo normal |
| `depth` | A cuántos píxeles están los ojos. Son 1000; con menos se nota más la profundidad |
| `sparks`, `lamps` | Las chispas y la luz de los receptores (`true` o `false`) |
| `opponentSparks` | Cuántas chispas hace el oponente, de 0 a 1 |
| `keep2D` | Muestra también las notas de siempre |

`setRTXNotes(nombre, {opciones})` las cambia en el medio de la canción, y `removeRTXNotes(nombre)` vuelve a las de siempre. Todas juntas también se
mueven y se giran: `setRTXAngle('notas', -35, 0, 0)` las acuesta como una pista.

**Los modcharts las mueven**, con la profundidad y los giros de verdad:

- Los de FunkinModchart (de TheoDev), y los de Modcharting Tools en los engines que los pasan por ahí, como Flux. Con más de un `playfield`
  también.
- Los que mueven las notas del juego desde un script (`noteTweenX`, `setPropertyFromGroup`...): en 3D quedan donde el juego las pone.

## Con sus clases

```haxe
import flux3drtx.flixel.RtxScene;
import flux3drtx.model.RtxMaterial;
import flux3drtx.model.RtxShapes;
import flux3drtx.scene.RtxLight;
import flux3drtx.scene.RtxModel;

var escena = new RtxScene('high'); // es un FlxSprite: tiene alpha, cameras, shader...
var bola = escena.world.add(new RtxModel(RtxShapes.sphere(), new RtxMaterial().setColor(0xFF4040)));
bola.material.roughness = 0.1;
escena.world.add(new RtxLight(0xFFC080, 6)).setPosition(2, 2, 2);
escena.view.setPosition(0, 1, 5);
add(escena);
```

## Los modelos

| Archivo | Qué se lee |
|---|---|
| `.glb`, `.gltf` | Formas, materiales, huesos, animaciones, `shape keys`, cámaras y lámparas. Es el que mejor exporta Blender. Comprimido con Draco o meshopt, no |
| `.obj` | Con sus materiales del `.mtl` y los colores de los vértices |
| `.md2` | Los personajes de Quake 2, con sus animaciones |
| `.stl`, `.ply` | De texto y binarios, con los colores del `.ply` |

## En un engine

1. En `Project.xml`: `<haxelib name="flux3drtx" />`. (O copiar la carpeta `src`, agregarla con `<classpath>` y sumar
   `<haxeflag name="--macro" value="include('flux3drtx')" />`.)
2. Conectarlo con el engine, una vez. En Psych, por ejemplo:

```haxe
import flux3drtx.flixel.RtxAssets;
import flux3drtx.flixel.RtxFunctions;

RtxFunctions.variables = () -> MusicBeatState.getVariables();       // donde quedan los sprites de Lua
RtxFunctions.findObject = name -> LuaUtils.getObjectDirectly(name); // 'boyfriend', un sprite de Lua...
RtxFunctions.onError = message -> PlayState.instance.addTextToDebug(message, FlxColor.RED);
RtxFunctions.addScene = (scene, front) -> front ? add(scene) : insert(members.indexOf(gfGroup), scene);
RtxAssets.readFile = path -> {                                      // 'models/casa.glb', 'images/pared.dds'
	var file = Paths.getPath(path);
	return FileSystem.exists(file) ? File.getBytes(file) : null;
};
```

3. Darles las funciones a los scripts: `for (name => func in RtxFunctions.functions())`, con `Lua_helper.add_callback(lua, name, func)` en Lua y
   `set(name, func)` en HScript.

Las notas en 3D no necesitan nada más en los engines que salieron de Psych: `RtxPsychNotes` busca sus clases por el nombre. Si tiene FunkinModchart,
se compila con `-D flux3drtx_funkinmodchart`. En un engine con más de cuatro teclas, `RtxPsychNotes.directionOf` dice para dónde apunta cada una. Para
un engine distinto se hace otro `RtxNoteReader` (le pasa a `RtxNoteField` dónde está cada nota) y se conecta en `RtxFunctions.makeReader` y
`RtxFunctions.addNotes`; para otra librería de modcharts, un `RtxNotePath`.

Ya viene conectado en [Flux Engine](https://github.com/darnellpsych-funkin/FNF-FluxEngine), que es donde se probó.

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

El formato se reconoce por lo que tiene adentro el archivo. No hace falta ninguna otra librería, y anda en todas las plataformas. En una escena,
si la placa entiende el formato comprimido, la imagen va comprimida y ocupa menos memoria.

| Archivo | Qué se lee |
|---|---|
| `.dds` | BC1 a BC7 (DXT1, DXT3, DXT5, ATI1, ATI2, BC6H para HDR y BC7), sin comprimir, con decimales, con paleta, ASTC, mipmaps y cubos |
| `.astc` | Todos los tamaños de bloque, de 4x4 a 12x12 (los colores HDR de ASTC no: quedan en violeta) |
| `.ktx`, `.ktx2` | ETC1, ETC2, EAC, ASTC, BC, PVRTC y sin comprimir. En `.ktx2` también con zlib; con Zstandard o Basis todavía no |
| `.pvr` | PVRTC de 2 y 4 bits, y los demás formatos de la versión 3 |
| `.pkm` | ETC1, ETC2 y EAC |
| `.vtf` | Las texturas de Source (Garry's Mod, Half-Life 2) |
| `.hdr`, `.pfm` | Imágenes HDR |
| `.png` | Todas las clases. Si el juego puede leerlas, las lee él, que es más rápido |
| `.tga`, `.bmp`, `.qoi`, `.psd`, `.gif`, `.ico`, `.cur`, `.tif`, `.pcx`, `.ppm`, `.pgm`, `.pbm`, `.pam`, `.sgi` | De un `.psd` se lee la imagen entera, y de un `.gif` el primer cuadro |

Los `.jpg` y `.webp` los lee el juego (Lime), como siempre.

## Lo que no hace

- Las sombras de las lámparas son solo con los rayos. Sin ellos, hace sombra el sol.
- Los rayos ven hasta cuatro dibujos en 2D (los personajes) y no ven las cosas transparentes.
- Los personajes con atlas de Adobe Animate todavía no se pueden poner en una escena.
- Las notas en 3D van en el HUD y se dibujan sin rayos. Con las clases se pueden poner adentro de una escena (`RtxNoteField` es un grupo como
  cualquier otro), pero con las funciones de los scripts todavía no.
- No lee `.fbx` ni `.dae`: con Blender se pasan a `.glb`.

## Cómo se probó

- `tests/probar.sh` hace 95 imágenes y compara cada una con lo que ve otro programa: Pillow e ImageMagick (las de siempre y BC1 a BC7), astcenc
  (ASTC) y Mesa (ETC). BC1 a BC7, ETC y ASTC van también con bloques al azar, que pasan por todas las formas posibles. De PVRTC no había otro
  programa para comparar: se comprueba que una imagen comprimida acá se parezca a la original. Los `.vtf` y los `.pvr` con otros formatos no
  tienen prueba.
- `tests/revisar_shaders.py` compila todos los shaders como los pide cada placa: GLSL 1.30, 3.30 y ES 3.00.
- `tests/pagina` es el motor solo en una página, sin ningún engine, y `dibujar.js` guarda lo que se ve. Las imágenes de arriba salen de ahí. Los
  modelos se probaron con los de ejemplo de Khronos (animaciones, formas, relieve, datos dispersos) y con otros hechos para la prueba.
- Las notas en 3D se probaron en Flux Engine: con skins de colores, con una pixel, para arriba y para abajo, con siete teclas, con notas que hacen
  daño y con dos `playfields`. Con 19 modificadores de FunkinModchart, las cuatro puntas de cada nota quedan a menos de medio píxel de donde las
  pone la librería. Con varios giros a la vez en las notas que están muy cerca de los ojos se separan hasta 48, porque la librería calcula la
  perspectiva de una forma aproximada.

## Licencia y créditos

[Eclipse Public License 2.0](LICENSE). Si lo usas en tu engine, dale los créditos a **joaquinalonso** (darnellpsych-funkin).

El código está escrito desde cero con IA (Claude), a pedido de joaquinalonso, siguiendo la documentación pública de cada formato (Khronos,
Microsoft, Arm e Imagination) y cuentas conocidas de los gráficos en 3D: el modelo de luz GGX, la aproximación de Brian Karis para los reflejos,
"PBR Neutral" de Khronos y la de Krzysztof Narkowicz para los colores, FXAA de Timothy Lottes, y el filtro *à-trous* para sacar el ruido de los
rayos.
