// نماذج الشخصيات (رجل/امرأة) بصيغة CHR1: هيكل عظمي + شبكة مكسوّة (skinning) بألوان رؤوس.
// أُنتجت من حزمة Quaternius «Universal Base Characters» (CC0) بسكربتات tools/build_characters،
// مع تخفيف المثلثات وإزالة ملامح الوجه وإضافة طبقات الملابس (وضوء/صلاة) فوق الجسم.
//
// التخطيط (little-endian): "CHR1" · طول JSON (u32) · JSON {n, t, j:[{n,p,r}]} (محشوّ لمضاعف 4)
// · المواضع f32[n*3] · مفاصل u8[n*4] · أوزان u8[n*4] (مجموعها 255) · ألوان u8[n*3] (+حشو) · فهارس u16[t*3].
import 'dart:convert';
import 'dart:typed_data';

class CharModel {
  CharModel(this.names, this.parent, this.rest, this.pos, this.ji, this.wt, this.col, this.idx);

  final List<String> names;
  final List<int> parent; // -1 للجذر، والأب يسبق ابنه دائمًا
  final Float64List rest; // موضع كل مفصل (x,y,z) في وضعية الراحة
  final Float32List pos; // مواضع الرؤوس في وضعية الراحة
  final Uint8List ji; // أربعة مفاصل لكل رأس
  final Uint8List wt; // أوزانها (0..255)
  final Uint8List col; // لون كل رأس (r,g,b)
  final Uint16List idx; // كل ثلاثة = مثلث

  late final Map<String, int> jointIndex = {for (var i = 0; i < names.length; i++) names[i]: i};

  int get vertexCount => pos.length ~/ 3;
  int get triangleCount => idx.length ~/ 3;

  static CharModel parse(ByteData d) {
    if (d.lengthInBytes < 8 || d.getUint32(0, Endian.little) != 0x31524843) {
      throw const FormatException('ليس ملف CHR1');
    }
    final jl = d.getUint32(4, Endian.little);
    final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    final j = jsonDecode(utf8.decode(bytes.sublist(8, 8 + jl))) as Map<String, dynamic>;
    final n = j['n'] as int, t = j['t'] as int;
    final joints = j['j'] as List;
    final names = <String>[];
    final parent = <int>[];
    final rest = Float64List(joints.length * 3);
    for (var i = 0; i < joints.length; i++) {
      final e = joints[i] as Map;
      names.add(e['n'] as String);
      parent.add(e['p'] as int);
      final r = e['r'] as List;
      for (var k = 0; k < 3; k++) {
        rest[i * 3 + k] = (r[k] as num).toDouble();
      }
    }
    var o = 8 + jl;
    final pos = Float32List(n * 3);
    for (var i = 0; i < n * 3; i++) {
      pos[i] = d.getFloat32(o + i * 4, Endian.little);
    }
    o += n * 12;
    final ji = Uint8List.fromList(bytes.sublist(o, o + n * 4));
    o += n * 4;
    final wt = Uint8List.fromList(bytes.sublist(o, o + n * 4));
    o += n * 4;
    final col = Uint8List.fromList(bytes.sublist(o, o + n * 3));
    o += n * 3 + (4 - (n * 3) % 4) % 4;
    final idx = Uint16List(t * 3);
    for (var i = 0; i < t * 3; i++) {
      idx[i] = d.getUint16(o + i * 2, Endian.little);
    }
    return CharModel(names, parent, rest, pos, ji, wt, col, idx);
  }
}
