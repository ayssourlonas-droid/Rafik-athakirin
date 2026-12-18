// قارئ مبسّط لملفات GLB (glTF 2.0 الثنائية) بلغة Dart فقط، دون ويب ولا إنترنت.
// يقرأ العقد (إزاحة + دوران) وشبكة المثلثات الأولى لكل جسم (POSITION + indices).
// يكفي للدمية المؤقتة (أجزاء صلبة بلا هيكل عظمي ولا حركات ولا خامات)؛
// لا يدعم skins ولا animations ولا scale ولا matrix ولا byteStride.
import 'dart:convert';
import 'dart:typed_data';

class GlbNode {
  const GlbNode(this.name, this.parent, this.children, this.t, this.q, this.mesh);

  final String name;
  final int parent; // -1 للجذر
  final List<int> children;
  final List<double> t; // الإزاحة x,y,z
  final List<double> q; // الدوران (رباعي) x,y,z,w
  final int mesh; // -1 بلا شبكة
}

class GlbMesh {
  const GlbMesh(this.positions, this.indices);

  final Float32List positions; // x,y,z متتابعة
  final Uint32List indices; // كل ثلاثة = مثلث
}

class GlbModel {
  const GlbModel(this.nodes, this.meshes, this.baseColor);

  final List<GlbNode> nodes;
  final List<GlbMesh> meshes;
  final List<double> baseColor; // r,g,b ضمن 0..1

  int get triangleCount {
    var n = 0;
    for (final nd in nodes) {
      if (nd.mesh >= 0) n += meshes[nd.mesh].indices.length ~/ 3;
    }
    return n;
  }

  static GlbModel parse(ByteData data) {
    if (data.lengthInBytes < 28 || data.getUint32(0, Endian.little) != 0x46546C67) {
      throw const FormatException('ليس ملف GLB');
    }
    final jsonLen = data.getUint32(12, Endian.little);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final j = jsonDecode(utf8.decode(bytes.sublist(20, 20 + jsonLen))) as Map<String, dynamic>;
    final binStart = 20 + jsonLen + 8; // بعد ترويسة الجزء الثنائي (طول + نوع)

    final views = j['bufferViews'] as List;
    final accessors = j['accessors'] as List;

    int offsetOf(Map a) {
      final bv = views[a['bufferView'] as int] as Map;
      return binStart + ((bv['byteOffset'] ?? 0) as int) + ((a['byteOffset'] ?? 0) as int);
    }

    Float32List readVec3(int ai) {
      final a = accessors[ai] as Map;
      final n = (a['count'] as int) * 3;
      final off = offsetOf(a);
      final out = Float32List(n);
      for (var i = 0; i < n; i++) {
        out[i] = data.getFloat32(off + i * 4, Endian.little);
      }
      return out;
    }

    Uint32List readIndices(int ai) {
      final a = accessors[ai] as Map;
      final n = a['count'] as int;
      final off = offsetOf(a);
      final ct = a['componentType'] as int;
      final out = Uint32List(n);
      for (var i = 0; i < n; i++) {
        out[i] = switch (ct) {
          5121 => data.getUint8(off + i),
          5123 => data.getUint16(off + i * 2, Endian.little),
          _ => data.getUint32(off + i * 4, Endian.little),
        };
      }
      return out;
    }

    final meshes = <GlbMesh>[];
    for (final m in j['meshes'] as List) {
      final p = ((m as Map)['primitives'] as List).first as Map;
      meshes.add(GlbMesh(
        readVec3((p['attributes'] as Map)['POSITION'] as int),
        readIndices(p['indices'] as int),
      ));
    }

    final raw = j['nodes'] as List;
    final parent = List<int>.filled(raw.length, -1);
    for (var i = 0; i < raw.length; i++) {
      for (final c in ((raw[i] as Map)['children'] ?? const []) as List) {
        parent[c as int] = i;
      }
    }
    List<double> vec(Object? v, List<double> d) =>
        v == null ? d : [for (final e in v as List) (e as num).toDouble()];
    final nodes = <GlbNode>[
      for (var i = 0; i < raw.length; i++)
        GlbNode(
          ((raw[i] as Map)['name'] ?? 'node$i') as String,
          parent[i],
          [for (final c in ((raw[i] as Map)['children'] ?? const []) as List) c as int],
          vec((raw[i] as Map)['translation'], const [0.0, 0.0, 0.0]),
          vec((raw[i] as Map)['rotation'], const [0.0, 0.0, 0.0, 1.0]),
          ((raw[i] as Map)['mesh'] ?? -1) as int,
        ),
    ];

    var color = const [0.8, 0.76, 0.68];
    final mats = j['materials'] as List?;
    if (mats != null && mats.isNotEmpty) {
      final f = ((mats.first as Map)['pbrMetallicRoughness'] as Map?)?['baseColorFactor'];
      if (f != null) color = [for (final e in (f as List).take(3)) (e as num).toDouble()];
    }
    return GlbModel(nodes, meshes, color);
  }
}
