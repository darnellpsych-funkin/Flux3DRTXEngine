import flux3drtx.texture.RtxImage;
import flux3drtx.texture.RtxTextures;
import haxe.io.Bytes;

/**
 * Lee las muestras de `hacer_muestras.py` y las compara con lo que tenía que salir.
 * `haxe -cp src -cp tests -main PruebaTexturas -js prueba.js && node prueba.js CARPETA`
 */
class PruebaTexturas
{
  static function leer(path:String):Bytes
  {
    var file:Dynamic = js.Syntax.code("require('fs').readFileSync({0})", path);
    return Bytes.ofData(js.Syntax.code("{0}.buffer.slice({0}.byteOffset, {0}.byteOffset + {0}.byteLength)", file));
  }

  static function main():Void
  {
    var folder:String = js.Syntax.code("process.argv[2]");
    var lista:Array<Dynamic> = haxe.Json.parse(leer('$folder/lista.json').toString());
    var bien:Int = 0;
    for (muestra in lista)
    {
      var nombre:String = muestra.archivo;
      var data:Bytes = leer('$folder/$nombre');
      var antes:Float = js.lib.Date.now();
      var image:Null<RtxImage> = RtxTextures.read(data, nombre);
      var tardo:Float = js.lib.Date.now() - antes;
      var problema:String = '';
      if (image == null) problema = 'no se pudo leer';
      else if (image.width != muestra.ancho || image.height != muestra.alto) problema = 'mide ${image.width}x${image.height}';
      else if (muestra.parecido != null)
      {
        // (sin nada exacto con qué comparar: que se parezca a la imagen original, en decibeles)
        var bueno:Bytes = leer('$folder/$nombre.rgba');
        var suma:Float = 0;
        for (i in 0...bueno.length) suma += Math.pow(image.pixels.get(i) - bueno.get(i), 2);
        var parecido:Float = 10 * Math.log(255 * 255 / (suma / bueno.length)) / Math.log(10);
        if (parecido < muestra.parecido) problema = 'se parece poco: $parecido dB';
      }
      else if (muestra.decimales == true)
      {
        var bueno:Bytes = leer('$folder/$nombre.floats');
        var peor:Float = 0;
        for (i in 0...image.width * image.height * 4)
        {
          var diferencia:Float = Math.abs(image.floats.getFloat(i * 4) - bueno.getFloat(i * 4)) / Math.max(1e-6, Math.abs(bueno.getFloat(i * 4)));
          if (diferencia > peor) peor = diferencia;
        }
        if (peor > muestra.tolerancia) problema = 'se aleja hasta $peor';
      }
      else
      {
        var bueno:Bytes = leer('$folder/$nombre.rgba');
        var peor:Int = 0;
        var distintos:Int = 0;
        var primero:Int = -1;
        for (i in 0...image.width * image.height * 4)
        {
          var valor:Int;
          if (muestra.hdr == true)
          {
            var x:Float = image.floats.getFloat(i * 4);
            valor = Std.int(Math.max(0, Math.min(1, x)) * 255);
          }
          else
            valor = image.pixels.get(i);
          if (muestra.canales != null && (i & 3) >= muestra.canales) continue;
          var diferencia:Int = valor - bueno.get(i);
          if (diferencia < 0) diferencia = -diferencia;
          // (con transparencia total no importa el color)
          if ((i & 3) < 3 && bueno.get(i | 3) == 0 && (muestra.hdr == true || image.pixels.get(i | 3) == 0)) continue;
          if (diferencia > muestra.tolerancia)
          {
            distintos++;
            if (primero < 0) primero = i;
          }
          if (diferencia > peor) peor = diferencia;
        }
        if (distintos > 0)
        {
          problema = '$distintos valores distintos (hasta $peor); el primero en ${(primero >> 2) % image.width},${Std.int((primero >> 2) / image.width)} canal ${primero & 3}: '
            + '${image.hdr ? '' + image.floats.getFloat(primero * 4) : '' + image.pixels.get(primero)} y era ${bueno.get(primero)}';
        }
      }
      if (problema == '') bien++;
      js.Syntax.code("console.log({0})", '${problema == '' ? 'bien ' : 'MAL  '} $nombre: ${image == null ? '-' : image.toString()} ${tardo}ms $problema');
    }
    js.Syntax.code("console.log({0})", '$bien de ${lista.length}');
  }
}
