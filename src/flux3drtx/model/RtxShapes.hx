package flux3drtx.model;

/**
 * Las formas que no hace falta traer de otro programa.
 */
class RtxShapes
{
  /**
   * Una caja, con el medio en el centro.
   */
  public static function box(width:Float = 1, height:Float = 1, depth:Float = 1):RtxMesh
  {
    var positions:Array<Float> = [];
    var normals:Array<Float> = [];
    var uvs:Array<Float> = [];
    var indices:Array<Int> = [];
    // para dónde mira cada cara, y para dónde van su ancho y su alto
    for (side in [
      [0, 0, 1, 1, 0, 0, 0, 1, 0], [0, 0, -1, -1, 0, 0, 0, 1, 0], [1, 0, 0, 0, 0, -1, 0, 1, 0], [-1, 0, 0, 0, 0, 1, 0, 1, 0], [0, 1, 0, 1, 0, 0, 0, 0, -1],
      [0, -1, 0, 1, 0, 0, 0, 0, 1]
    ])
    {
      var start:Int = positions.length;
      for (corner in [[-1, -1], [1, -1], [1, 1], [-1, 1]])
      {
        positions.push((side[0] + side[3] * corner[0] + side[6] * corner[1]) * width / 2);
        positions.push((side[1] + side[4] * corner[0] + side[7] * corner[1]) * height / 2);
        positions.push((side[2] + side[5] * corner[0] + side[8] * corner[1]) * depth / 2);
        for (c in 0...3) normals.push(side[c]);
        uvs.push((corner[0] + 1) / 2);
        uvs.push((1 - corner[1]) / 2);
      }
      start = Std.int(start / 3);
      for (i in [0, 1, 2, 0, 2, 3]) indices.push(start + i);
    }
    return new RtxMesh(positions, indices, normals, uvs);
  }

  /**
   * Un piso, que mira para arriba.
   */
  public static function floor(width:Float = 10, depth:Float = 10):RtxMesh
  {
    var x:Float = width / 2;
    var z:Float = depth / 2;
    return new RtxMesh([-x, 0, z, x, 0, z, x, 0, -z, -x, 0, -z], [0, 1, 2, 0, 2, 3], [0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0], [0, 1, 1, 1, 1, 0, 0, 0]);
  }

  /**
   * Una pared, que mira para la cámara (Z positiva).
   */
  public static function wall(width:Float = 1, height:Float = 1):RtxMesh
  {
    var x:Float = width / 2;
    var y:Float = height / 2;
    return new RtxMesh([-x, -y, 0, x, -y, 0, x, y, 0, -x, y, 0], [0, 1, 2, 0, 2, 3], [0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1], [0, 1, 1, 1, 1, 0, 0, 0]);
  }

  /**
   * Una bola.
   * @param sides Cuántas partes tiene de contorno: con pocas se ve cuadrada, como en los juegos viejos.
   */
  public static function sphere(size:Float = 1, sides:Int = 32):RtxMesh
  {
    var profile:Array<Array<Float>> = [];
    var rows:Int = sides < 6 ? 3 : sides >> 1;
    for (i in 0...rows + 1)
    {
      var a:Float = Math.PI * i / rows;
      profile.push([Math.sin(a) * size / 2, Math.cos(a) * size / 2, Math.sin(a), Math.cos(a)]);
    }
    return turned(profile, sides);
  }

  public static function cylinder(width:Float = 1, height:Float = 1, sides:Int = 32):RtxMesh
  {
    var r:Float = width / 2;
    var h:Float = height / 2;
    return turned([[0, h, 0, 1], [r, h, 0, 1], [r, h, 1, 0], [r, -h, 1, 0], [r, -h, 0, -1], [0, -h, 0, -1]], sides);
  }

  public static function cone(width:Float = 1, height:Float = 1, sides:Int = 32):RtxMesh
  {
    var r:Float = width / 2;
    var h:Float = height / 2;
    var length:Float = Math.sqrt(r * r + height * height);
    var nx:Float = height / length;
    var ny:Float = r / length;
    return turned([[0.0001, h, nx, ny], [r, -h, nx, ny], [r, -h, 0, -1], [0, -h, 0, -1]], sides);
  }

  /**
   * Una dona.
   */
  public static function torus(width:Float = 1, thickness:Float = 0.3, sides:Int = 32):RtxMesh
  {
    var profile:Array<Array<Float>> = [];
    var small:Int = sides < 8 ? 4 : sides >> 1;
    var r:Float = thickness / 2;
    for (i in 0...small + 1)
    {
      var a:Float = 2 * Math.PI * i / small;
      profile.push([width / 2 - r + Math.sin(a) * r, Math.cos(a) * r, Math.sin(a), Math.cos(a)]);
    }
    return turned(profile, sides);
  }

  /**
   * Gira un contorno alrededor del eje Y. De cada punto: a qué distancia del eje está, su altura, y para dónde mira.
   */
  public static function turned(profile:Array<Array<Float>>, sides:Int = 32):RtxMesh
  {
    var positions:Array<Float> = [];
    var normals:Array<Float> = [];
    var uvs:Array<Float> = [];
    var indices:Array<Int> = [];
    if (sides < 3) sides = 3;
    var rows:Int = profile.length;
    for (i in 0...sides + 1)
    {
      var a:Float = 2 * Math.PI * i / sides;
      var c:Float = Math.cos(a);
      var s:Float = Math.sin(a);
      for (j in 0...rows)
      {
        var point:Array<Float> = profile[j];
        positions.push(point[0] * s);
        positions.push(point[1]);
        positions.push(point[0] * c);
        normals.push(point[2] * s);
        normals.push(point[3]);
        normals.push(point[2] * c);
        uvs.push(i / sides);
        uvs.push(j / (rows - 1));
      }
    }
    for (i in 0...sides)
    {
      for (j in 0...rows - 1)
      {
        // (entre dos puntos en el mismo lugar no hay nada: es una esquina)
        if (profile[j][0] == profile[j + 1][0] && profile[j][1] == profile[j + 1][1]) continue;
        var a:Int = i * rows + j;
        var b:Int = a + rows;
        if (profile[j + 1][0] > 0.0002) for (k in [a, a + 1, b + 1]) indices.push(k);
        if (profile[j][0] > 0.0002) for (k in [a, b + 1, b]) indices.push(k);
      }
    }
    return new RtxMesh(positions, indices, normals, uvs);
  }
}
