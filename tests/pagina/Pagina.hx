import flux3drtx.files.RtxModels;
import flux3drtx.gl.Gl;
import flux3drtx.gl.RtxGpu;
import flux3drtx.model.RtxMaterial;
import flux3drtx.model.RtxMesh;
import flux3drtx.model.RtxShapes;
import flux3drtx.model.RtxTexture;
import flux3drtx.render.RtxQuality;
import flux3drtx.render.RtxRenderer;
import flux3drtx.scene.RtxActor;
import flux3drtx.scene.RtxLight;
import flux3drtx.scene.RtxModel;
import flux3drtx.scene.RtxNode;
import flux3drtx.scene.RtxWorld;
import flux3drtx.texture.RtxImage;
import flux3drtx.texture.RtxTextures;
import haxe.io.Bytes;

/**
 * El motor solo, en una página: dibuja escenas de prueba con WebGL 2, sin Lime ni Flixel.
 */
class Pagina
{
  static var canvas:js.html.CanvasElement;
  static var renderer:RtxRenderer;
  static var world:RtxWorld;
  static var scene:String = '';
  static var move:Float->Void = function(_) {};
  static var messages:Array<String> = [];

  // El modelo que se va a mostrar, y las imágenes que ya leyó el navegador (los .jpg)
  static var modelName:String = '';
  static var modelFiles:Map<String, Bytes> = new Map();
  static var pictures:Map<String, RtxImage> = new Map();
  static var actor:RtxActor;

  static function key(data:Bytes):String
    return data.length + ':' + data.sub(0, Std.int(Math.min(data.length, 600))).toHex();

  static function setModel(name:String, files:Array<{name:String, data:js.lib.ArrayBuffer}>, images:Array<{data:js.lib.ArrayBuffer, width:Int, height:Int, pixels:js.lib.ArrayBuffer}>):Void
  {
    modelName = name;
    for (file in files) modelFiles.set(file.name, Bytes.ofData(file.data));
    for (image in images) pictures.set(key(Bytes.ofData(image.data)), new RtxImage(image.width, image.height, Bytes.ofData(image.pixels), 'JPG'));
    scene = '';
  }

  /**
   * Un modelo de un archivo, en un piso, del tamaño de una persona.
   */
  static function show():Void
  {
    actor = RtxModels.read(modelFiles.get(modelName), modelName, modelFiles.get);
    if (actor == null) throw 'no se leyó $modelName';
    world.add(actor);
    put(RtxShapes.floor(30, 30), material(0xB8BCC4, 0.35, 0, checks(0xFFFFFF, 0xC8C8C8, 30)), 0, 0, 0);
    actor.update(0);
    world.root.place();
    var low:Array<Float> = [1e9, 1e9, 1e9];
    var high:Array<Float> = [-1e9, -1e9, -1e9];
    for (model in actor.models())
    {
      if (model.deform != null) model.deform.update(model.mesh, model.world);
      var m = model.world;
      var a = model.mesh;
      for (i in 0...8)
      {
        var x:Float = i & 1 == 0 ? a.minX : a.maxX;
        var y:Float = i & 2 == 0 ? a.minY : a.maxY;
        var z:Float = i & 4 == 0 ? a.minZ : a.maxZ;
        var p:Array<Float> = [m.pointX(x, y, z), m.pointY(x, y, z), m.pointZ(x, y, z)];
        for (c in 0...3)
        {
          low[c] = Math.min(low[c], p[c]);
          high[c] = Math.max(high[c], p[c]);
        }
      }
    }
    var size:Float = 2 / Math.max(high[1] - low[1], Math.max(high[0] - low[0], high[2] - low[2]) * 0.8);
    actor.setScale(size);
    actor.setPosition(-(low[0] + high[0]) / 2 * size, -low[1] * size + 0.001, -(low[2] + high[2]) / 2 * size);
    world.camera.setPosition(1.6, 1.7, 3.6);
    world.camera.fov = 45;
    world.camera.lookAt(0, 0.9, 0);
    js.Browser.console.log('$modelName: ${actor.models().length} modelos, animaciones ${actor.names()}, ${[for (animation in actor.animations) Math.round(animation.length * 100) / 100]} s');
    var last:Float = 0;
    move = function(time) {
      actor.update(time - last);
      last = time;
    };
  }

  static function main():Void
  {
    canvas = cast js.Browser.document.getElementById('lienzo');
    RtxGpu.warn = function(message) {
      messages.push(message);
      js.Browser.console.warn(message);
    };
    var gl:GlContext = cast canvas.getContext('webgl2', {antialias: false, preserveDrawingBuffer: true, alpha: false});
    RtxGpu.start(gl);
    js.Syntax.code('window.dibujar = {0}', draw);
    js.Syntax.code('window.avisos = {0}', messages);
    js.Syntax.code('window.modelo = {0}', setModel);
    RtxTextures.others = function(data) return pictures.get(key(data));
    js.Browser.document.title = 'listo';
  }

  /**
   * Dibuja `frames` cuadros de una escena y devuelve la imagen en base64 (RGBA).
   */
  static function draw(name:String, quality:String, frames:Int, width:Int, height:Int, time:Float, step:Float, ?options:Dynamic):Dynamic
  {
    var gl:GlContext = RtxGpu.gl;
    if (name != scene)
    {
      scene = name;
      world = new RtxWorld();
      move = function(_) {};
      switch (name)
      {
        case 'cuarto': room();
        case 'escenario': stage();
        case 'formas': shapes();
        case 'modelo': show();
        default: throw 'No hay una escena "$name"';
      }
      if (renderer != null) renderer.forget();
    }
    if (renderer == null) renderer = new RtxRenderer(RtxQuality.named(quality));
    else
      renderer.setQuality(RtxQuality.named(quality));
    if (options != null)
    {
      for (key in Reflect.fields(options))
      {
        var value:Dynamic = Reflect.field(options, key);
        if (Reflect.hasField(renderer.quality, key)) Reflect.setField(renderer.quality, key, value);
        else if (key == 'transparent') world.transparent = value;
        else if (key == 'play') actor.play(value, true, 1, 0);
        else if (key == 'shape') actor.setShape(value[0], value[1]);
        else if (key == 'turn') actor.angleY = value;
        else if (key == 'camera') world.camera.setPosition(value[0], value[1], value[2]);
        else if (key == 'aim') world.camera.lookAt(value[0], value[1], value[2]);
      }
    }
    var start:Float = haxe.Timer.stamp();
    var ok:Bool = true;
    for (i in 0...frames)
    {
      move(time + i * step);
      ok = renderer.render(world, width, height) && ok;
      gl.finish();
    }
    var seconds:Float = haxe.Timer.stamp() - start;
    var data:js.lib.Uint8Array = new js.lib.Uint8Array(width * height * 4);
    renderer.output.use();
    gl.readPixels(0, 0, width, height, Gl.RGBA, Gl.UNSIGNED_BYTE, data);
    var errors:Array<Int> = [];
    var error:Int = gl.getError();
    while (error != 0 && errors.length < 10)
    {
      errors.push(error);
      error = gl.getError();
    }
    return {
      ok: ok,
      rayos: renderer.traced,
      objetos: renderer.drawn,
      porCuadro: Math.round(seconds / frames * 1000),
      errores: errors,
      imagen: haxe.crypto.Base64.encode(Bytes.ofData(data.buffer))
    };
  }

  //
  // Imágenes hechas acá mismo
  //

  static function paint(width:Int, height:Int, color:Int->Int->Int, repeat:Bool = true):RtxTexture
  {
    var data:Bytes = Bytes.alloc(width * height * 4);
    for (y in 0...height)
    {
      for (x in 0...width)
      {
        var c:Int = color(x, y);
        var at:Int = (y * width + x) * 4;
        data.set(at, (c >> 16) & 255);
        data.set(at + 1, (c >> 8) & 255);
        data.set(at + 2, c & 255);
        data.set(at + 3, (c >> 24) & 255);
      }
    }
    return RtxTexture.from(new RtxImage(width, height, data), repeat);
  }

  static function mix(a:Int, b:Int, amount:Float):Int
  {
    var out:Int = 0xFF << 24;
    for (shift in [0, 8, 16])
    {
      var from:Int = (a >> shift) & 255;
      var to:Int = (b >> shift) & 255;
      out |= Std.int(from + (to - from) * amount) << shift;
    }
    return out;
  }

  static function noise(x:Int, y:Int, size:Int):Float
  {
    function at(i:Int, j:Int):Float
    {
      var h:Int = ((i % size + size) % size) * 374761393 + ((j % size + size) % size) * 668265263;
      h = (h ^ (h >>> 13)) * 1274126177;
      return ((h ^ (h >>> 16)) & 1023) / 1023;
    }
    return at(x, y);
  }

  static function smooth(x:Float, y:Float, size:Int):Float
  {
    var i:Int = Math.floor(x);
    var j:Int = Math.floor(y);
    var u:Float = x - i;
    var v:Float = y - j;
    u = u * u * (3 - 2 * u);
    v = v * v * (3 - 2 * v);
    var a:Float = noise(i, j, size) + (noise(i + 1, j, size) - noise(i, j, size)) * u;
    var b:Float = noise(i, j + 1, size) + (noise(i + 1, j + 1, size) - noise(i, j + 1, size)) * u;
    return a + (b - a) * v;
  }

  static function clouds(x:Int, y:Int, size:Int):Float
  {
    var sum:Float = 0;
    var weight:Float = 0.5;
    var cells:Int = 4;
    for (i in 0...5)
    {
      sum += smooth(x * cells / size, y * cells / size, cells) * weight;
      weight *= 0.5;
      cells *= 2;
    }
    return sum;
  }

  static function checks(a:Int, b:Int, count:Int):RtxTexture
    return paint(256, 256, function(x, y) return mix((Std.int(x * count / 256) + Std.int(y * count / 256)) % 2 == 0 ? a : b, 0, clouds(x, y, 256) * 0.15));

  static function bricks():RtxTexture
  {
    return paint(256, 256, function(x, y) {
      var row:Int = y >> 5;
      var column:Int = (x + (row & 1) * 32) >> 6;
      var border:Bool = (y & 31) < 3 || ((x + (row & 1) * 32) & 63) < 3;
      if (border) return mix(0x6B6560, 0x4A4542, clouds(x, y, 256));
      return mix(mix(0x8C4636, 0x6B3228, noise(column, row, 64)), 0x3A1D18, clouds(x, y, 256) * 0.7);
    });
  }

  /**
   * Un muñeco dibujado con círculos y cajas: hace de personaje en 2D.
   */
  static function doll():RtxTexture
  {
    var w:Int = 256;
    var h:Int = 384;
    var data:Bytes = Bytes.alloc(w * h * 4);
    function shape(color:Int, inside:Float->Float->Float):Void
    {
      for (y in 0...h)
      {
        for (x in 0...w)
        {
          var d:Float = inside(x, y);
          if (d > 5) continue;
          var at:Int = (y * w + x) * 4;
          var c:Int = d > 0 ? 0x101014 : color;
          var cover:Float = d > 4 ? 5 - d : 1;
          for (k in 0...3) data.set(at + k, Std.int(data.get(at + k) * (1 - cover) + ((c >> (16 - k * 8)) & 255) * cover));
          data.set(at + 3, Std.int(Math.max(data.get(at + 3), cover * 255)));
        }
      }
    }
    function capsule(ax:Float, ay:Float, bx:Float, by:Float, r:Float):Float->Float->Float
    {
      return function(x, y) {
        var dx:Float = bx - ax;
        var dy:Float = by - ay;
        var length:Float = dx * dx + dy * dy;
        var t:Float = length == 0 ? 0 : ((x - ax) * dx + (y - ay) * dy) / length;
        t = t < 0 ? 0 : (t > 1 ? 1 : t);
        return Math.sqrt((x - ax - dx * t) * (x - ax - dx * t) + (y - ay - dy * t) * (y - ay - dy * t)) - r;
      };
    }
    shape(0x2B3A67, capsule(104, 270, 92, 350, 18));
    shape(0x2B3A67, capsule(152, 270, 168, 350, 18));
    shape(0xE9E4D8, capsule(80, 364, 100, 364, 12));
    shape(0xE9E4D8, capsule(160, 364, 184, 364, 12));
    shape(0xF2C9A0, capsule(84, 190, 48, 240, 13));
    shape(0x2FB38E, capsule(128, 190, 128, 250, 42));
    shape(0xF2C9A0, capsule(172, 190, 206, 150, 13));
    shape(0xF2C9A0, capsule(128, 100, 128, 104, 62));
    shape(0xE86A33, capsule(80, 62, 176, 62, 34));
    shape(0xE86A33, capsule(170, 76, 214, 84, 10));
    shape(0xFFFFFF, capsule(112, 108, 112, 118, 13));
    shape(0xFFFFFF, capsule(156, 108, 156, 118, 13));
    shape(0x101014, capsule(116, 112, 116, 118, 4));
    shape(0x101014, capsule(160, 112, 160, 118, 4));
    shape(0x7A2030, capsule(124, 142, 146, 142, 5));
    return RtxTexture.from(new RtxImage(w, h, data), false);
  }

  static function material(color:Int, roughness:Float = 0.8, metal:Float = 0, ?texture:RtxTexture):RtxMaterial
  {
    var result:RtxMaterial = new RtxMaterial();
    result.setColor(color);
    result.roughness = roughness;
    result.metal = metal;
    result.texture = texture;
    return result;
  }

  static function put(mesh:RtxMesh, material:RtxMaterial, x:Float, y:Float, z:Float, ?turn:Float):RtxModel
  {
    var model:RtxModel = world.add(new RtxModel(mesh, material));
    model.setPosition(x, y, z);
    if (turn != null) model.angleY = turn;
    return model;
  }

  static function person(x:Float, z:Float, tall:Float):RtxModel
  {
    var look:RtxMaterial = material(0xFFFFFF, 0.9, 0, doll());
    look.alphaCut = 0.5;
    look.doubleSided = true;
    look.flat = true;
    var model:RtxModel = put(RtxShapes.wall(tall * 256 / 384, tall), look, x, tall / 2 + 0.02, z);
    model.isSprite = true;
    return model;
  }

  /**
   * Una flecha gruesa.
   */
  static function arrow():RtxMesh
  {
    var shape:Array<Array<Float>> = [[0, 0.5], [0.5, 0], [0.24, 0], [0.24, -0.5], [-0.24, -0.5], [-0.24, 0], [-0.5, 0]];
    var positions:Array<Float> = [];
    var indices:Array<Int> = [];
    var deep:Float = 0.12;
    for (side in 0...2)
    {
      var z:Float = side == 0 ? deep : -deep;
      var start:Int = Std.int(positions.length / 3);
      for (p in shape)
      {
        positions.push(p[0]);
        positions.push(p[1]);
        positions.push(z);
      }
      for (t in [[0, 6, 1], [2, 5, 4], [2, 4, 3]]) for (k in (side == 0 ? [0, 1, 2] : [0, 2, 1])) indices.push(start + t[k]);
    }
    for (i in 0...shape.length)
    {
      var a:Array<Float> = shape[i];
      var b:Array<Float> = shape[(i + 1) % shape.length];
      var start:Int = Std.int(positions.length / 3);
      for (p in [[a[0], a[1], deep], [b[0], b[1], deep], [b[0], b[1], -deep], [a[0], a[1], -deep]]) for (k in 0...3) positions.push(p[k]);
      for (k in [0, 1, 2, 0, 2, 3]) indices.push(start + k);
    }
    return new RtxMesh(positions, indices);
  }

  //
  // Las escenas
  //

  static function room():Void
  {
    world.sky.setColors(0x5B8FD6, 0xBFD4E6, 0x5A5F66, 1);
    put(RtxShapes.floor(14, 14), material(0xFFFFFF, 0.25, 0, checks(0xC9C9C9, 0x4A4F5A, 14)), 0, 0, 0);
    put(RtxShapes.box(0.2, 4, 14), material(0xC23B3B, 0.9), -5, 2, 0);
    put(RtxShapes.box(0.2, 4, 14), material(0x3BA55C, 0.9), 5, 2, 0);
    put(RtxShapes.box(10, 4, 0.2), material(0xE8E2D6, 0.9), 0, 2, -5);
    put(RtxShapes.sphere(1.6), material(0xFFFFFF, 0.05, 1), -1.8, 0.8, -1.5);
    put(RtxShapes.sphere(1.2), material(0xFFC04D, 0.35, 1), 0.3, 0.6, 0.6);
    put(RtxShapes.sphere(0.9), material(0x4D7BFF, 0.2), 1.9, 0.45, 1.2);
    put(RtxShapes.box(1.4, 2.4, 1.4), material(0xE8E8E8, 0.8), 2.2, 1.2, -1.8, 25);
    put(RtxShapes.torus(1.4, 0.4), material(0xB060E0, 0.5), 2.2, 2.6, -1.8);
    var lamp:RtxMaterial = material(0x222222);
    lamp.setLight(0xFFB070, 6);
    put(RtxShapes.sphere(0.35), lamp, -3.6, 0.6, 1.6);
    var light:RtxLight = world.add(new RtxLight(0xFFB070, 3, 7));
    light.setPosition(-3.6, 0.6, 1.6);
    light.size = 0.17;
    world.camera.setPosition(0, 2, 7);
    world.camera.fov = 50;
    world.camera.lookAt(0, 1.1, 0);
    world.sun.side = 40;
    world.sun.height = 48;
    world.sun.softness = 0.03;
  }

  static function shapes():Void
  {
    put(RtxShapes.floor(30, 30), material(0x8A9099, 0.6, 0, checks(0xFFFFFF, 0xD0D0D0, 30)), 0, 0, 0);
    var meshes:Array<RtxMesh> = [RtxShapes.box(), RtxShapes.sphere(), RtxShapes.cylinder(), RtxShapes.cone(), RtxShapes.torus(), arrow()];
    var colors:Array<Int> = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F, 0xFFB347, 0xA060FF];
    for (i in 0...meshes.length)
    {
      for (j in 0...2) put(meshes[i], material(colors[i], j == 0 ? 0.15 : 0.7, j == 0 ? 1 : 0), (i - 2.5) * 1.5, 0.55, j * -2, 25);
    }
    world.camera.setPosition(0, 3, 6.5);
    world.camera.fov = 45;
    world.camera.lookAt(0, 0.3, -0.7);
  }

  static function stage():Void
  {
    world.sky.setColors(0x04050C, 0x1A1030, 0x050508, 1);
    world.sun.power = 0;
    world.setAmbient(0x8080B0, 0.3);
    world.fog.amount = 0.5;
    world.fog.color = 0x1A1230;
    world.fog.start = 8;
    world.fog.end = 40;
    // el piso mojado
    var wet:RtxMaterial = material(0x5A6272, 1, 0, paint(256, 256, function(x, y) return mix(0xFFFFFF, 0x8A8A8A, clouds(x, y, 256))));
    wet.surfaceMap = paint(256, 256, function(x, y) {
      var c:Float = clouds(x + 90, y + 40, 256);
      var rough:Float = c < 0.5 ? 0.04 : (c > 0.66 ? 0.6 : 0.04 + (c - 0.5) / 0.16 * 0.56);
      return 0xFF << 24 | Std.int(rough * 255) << 8;
    });
    wet.repeatX = wet.repeatY = 5;
    put(RtxShapes.floor(40, 40), wet, 0, 0, 0);
    // la pared
    var wall:RtxMaterial = material(0xFFFFFF, 0.85, 0, bricks());
    wall.repeatX = 7;
    wall.repeatY = 3;
    put(RtxShapes.wall(16, 7), wall, 0, 3.5, -4);
    // la tarima
    var wood:RtxMaterial = material(0xFFFFFF, 0.38, 0, paint(256, 256, function(x, y) {
      var plank:Int = x >> 5;
      if ((x & 31) < 1) return 0xFF2A1A10;
      return mix(mix(0xB07C4C, 0x8A5A34, noise(plank, 3, 64)), 0x5A3820, clouds(x * 6, y, 256) * 0.7);
    }));
    wood.repeatX = 4;
    put(RtxShapes.box(9, 0.35, 3.4), wood, 0, 0.17, -1.6);
    // los parlantes
    for (side in [-1, 1])
    {
      var x:Float = side * 4.1;
      put(RtxShapes.box(1.3, 2.6, 1.1), material(0x18181C, 0.5), x, 1.65, -2.4, -side * 15);
      for (i in 0...2)
      {
        var cone:RtxModel = put(RtxShapes.cylinder(i == 0 ? 0.95 : 0.6, 0.12), material(0x505058, 0.3, 0.8), x - side * 0.15, i == 0 ? 1.05 : 2.05, -1.82, -side * 15);
        cone.angleX = 90;
      }
    }
    // las flechas de neón
    var colors:Array<Int> = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
    var turns:Array<Float> = [90, 180, 0, -90];
    var arrows:Array<RtxModel> = [];
    var lamps:Array<RtxLight> = [];
    for (i in 0...4)
    {
      var neon:RtxMaterial = material(0x101010, 0.4);
      neon.setLight(colors[i], 3);
      neon.flat = true;
      var model:RtxModel = put(arrow(), neon, (i - 1.5) * 1.5, 4.1, -3.4);
      model.angleZ = turns[i];
      arrows.push(model);
      var light:RtxLight = world.add(new RtxLight(colors[i], 5, 8));
      light.setPosition((i - 1.5) * 1.5, 4.1, -2.9);
      lamps.push(light);
    }
    // los reflectores
    for (side in [-1, 1])
    {
      var spot:RtxLight = world.add(new RtxLight(side < 0 ? 0xFFDCA8 : 0xA8C8FF, 170, 18));
      spot.spot = true;
      spot.angle = 34;
      spot.setPosition(side * 4.5, 5.5, 3.5);
      spot.shadow = true;
      spot.size = 0.1;
      var dx:Float = side * 1.6 - spot.x;
      var dy:Float = 1.1 - spot.y;
      var dz:Float = -1.3 - spot.z;
      spot.angleX = Math.atan2(dy, Math.sqrt(dx * dx + dz * dz)) * 180 / Math.PI;
      spot.angleY = Math.atan2(-dx, -dz) * 180 / Math.PI;
    }
    person(-1.7, -1.1, 1.9).y += 0.35;
    var other:RtxModel = person(1.7, -1.1, 1.9);
    other.y += 0.35;
    other.scaleX = -1;
    // una bola de espejos
    var ball:RtxModel = put(RtxShapes.sphere(0.95, 26).faceted(), material(0xF0F0F8, 0.05, 1), 0, 3.05, -1.2);
    var sun:RtxModel = put(RtxShapes.sphere(0.5), material(0xE0B040, 0.2, 1), 3.3, 0.25, 1.2);
    put(RtxShapes.box(0.8, 0.8, 0.8), material(0x3060C0, 0.15), -3.4, 0.4, 1.1, 30);
    world.mirror = 0;
    world.look.glow = 0.9;
    world.look.vignette = 0.5;
    world.camera.setPosition(0, 2.1, 7);
    world.camera.fov = 46;
    world.camera.lookAt(0, 1.6, -1.5);
    move = function(time) {
      ball.angleY = time * 40;
      world.camera.x = Math.sin(time * 0.7) * 0.4;
      for (i in 0...4)
      {
        var beat:Float = Math.max(0, Math.sin(time * 5 + i * 1.6));
        arrows[i].material.light = 2 + beat * 4;
        lamps[i].power = 3 + beat * 6;
      }
    };
  }
}
