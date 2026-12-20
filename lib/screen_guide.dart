// دليل الوضوء والصلاة (تجريبي): شخصيتان (رجل/امرأة) بزيّين (وضوء/صلاة) ووضعيات متحركة.
// رسم برمجي كامل بلغة Dart (CustomPainter + drawVertices) مع skinning على الهيكل العظمي؛
// بلا ويب ولا إنترنت ولا إذن إضافي. النماذج من Quaternius (CC0) بعد تخفيفها وإضافة الملابس (انظر service_char.dart).
//
// الوضعيات: زوايا راديان (x,y,z) لكل مفصل حول محاور العالم تُطبَّق بعد حركة أبيه، فوق وقفة أساسية
// تُنزل الذراعين من وضعية T. صيغة الدوران: Rz·Ry·Rx. إزاحة الحوض (hips) لرفع الجسم أو خفضه.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'service_char.dart';
import 'theme_app.dart';

class _Pose {
  const _Pose(this.label, this.note, this.joints, {this.hips = const [0.0, 0.0, 0.0]});

  final String label;
  final String note;
  final Map<String, List<double>> joints;
  final List<double> hips;
}

// الوقفة الأساسية: إنزال الذراعين من وضعية T (حول Z) مع ميل خفيف للخارج
const Map<String, List<double>> _base = {
  'upperarm_l': [0.0, 0.0, -1.38],
  'upperarm_r': [0.0, 0.0, 1.38],
};

const List<_Pose> _prayerPoses = [
  _Pose('الوقوف', 'الوقفة المعتدلة.', {}),
  _Pose('التكبير', 'رفع اليدين عند تكبيرة الإحرام.', {
    'upperarm_l': [-0.8, 0.0, 0.0],
    'upperarm_r': [-0.8, 0.0, 0.0],
    'lowerarm_l': [-1.7, 0.0, 0.0],
    'lowerarm_r': [-1.7, 0.0, 0.0],
  }),
  _Pose('القيام', 'وضع اليدين على الصدر.', {
    'upperarm_l': [-0.5, 0.0, -0.25],
    'upperarm_r': [-0.5, 0.0, 0.25],
    'lowerarm_l': [-2.1, -0.8, 0.0],
    'lowerarm_r': [-2.1, 0.8, 0.0],
  }),
  _Pose('الركوع', 'الانحناء ووضع اليدين على الركبتين.', {
    'spine_01': [0.5, 0.0, 0.0],
    'spine_02': [0.45, 0.0, 0.0],
    'spine_03': [0.4, 0.0, 0.0],
    'neck_01': [-0.35, 0.0, 0.0],
    'upperarm_l': [0.7, 0.0, -0.1],
    'upperarm_r': [0.7, 0.0, 0.1],
  }),
  _Pose('السجود', 'الجبهة واليدان والركبتان على الأرض.', {
    'spine_01': [0.8, 0.0, 0.0],
    'spine_02': [0.7, 0.0, 0.0],
    'spine_03': [0.6, 0.0, 0.0],
    'neck_01': [-0.4, 0.0, 0.0],
    'Head': [-0.3, 0.0, 0.0],
    'thigh_l': [-0.25, 0.0, 0.0],
    'thigh_r': [-0.25, 0.0, 0.0],
    'calf_l': [1.82, 0.0, 0.0],
    'calf_r': [1.82, 0.0, 0.0],
    'foot_l': [1.3, 0.0, 0.0],
    'foot_r': [1.3, 0.0, 0.0],
    'upperarm_l': [-1.2, 0.0, -0.1],
    'upperarm_r': [-1.2, 0.0, 0.1],
  }, hips: [0.0, -0.46, 0.15]),
  _Pose('الجلوس', 'الجلوس على القدمين.', {
    'thigh_l': [-1.2, 0.0, 0.0],
    'thigh_r': [-1.2, 0.0, 0.0],
    'calf_l': [2.6, 0.0, 0.0],
    'calf_r': [2.6, 0.0, 0.0],
    'foot_l': [1.3, 0.0, 0.0],
    'foot_r': [1.3, 0.0, 0.0],
    'upperarm_l': [-0.15, 0.0, 0.0],
    'upperarm_r': [-0.15, 0.0, 0.0],
    'lowerarm_l': [-1.3, 0.0, 0.0],
    'lowerarm_r': [-1.3, 0.0, 0.0],
  }, hips: [0.0, -0.64, -0.05]),
];

const List<_Pose> _wuduPoses = [
  _Pose('الوقوف', 'الوقفة المعتدلة للوضوء.', {}),
  _Pose('غسل الكفين', 'غسل الكفين ثلاثًا.', {
    'upperarm_l': [-0.6, 0.0, -0.15],
    'upperarm_r': [-0.6, 0.0, 0.15],
    'lowerarm_l': [-1.4, -0.6, 0.0],
    'lowerarm_r': [-1.4, 0.6, 0.0],
  }),
  _Pose('المضمضة والاستنشاق', 'إدخال الماء إلى الفم والأنف باليد اليمنى.', {
    'upperarm_r': [-0.7, 0.0, 0.1],
    'lowerarm_r': [-2.5, 0.35, 0.0],
  }),
  _Pose('غسل الوجه', 'غسل الوجه ثلاثًا.', {
    'upperarm_l': [-0.8, 0.0, -0.1],
    'upperarm_r': [-0.8, 0.0, 0.1],
    'lowerarm_l': [-2.5, -0.3, 0.0],
    'lowerarm_r': [-2.5, 0.3, 0.0],
  }),
  _Pose('غسل اليدين', 'غسل اليدين إلى المرفقين، اليمنى أولًا.', {
    'upperarm_r': [-1.25, 0.0, 0.1],
    'lowerarm_r': [-0.15, 0.0, 0.0],
    'upperarm_l': [-0.6, 0.0, -0.2],
    'lowerarm_l': [-1.5, -1.0, 0.0],
  }),
  _Pose('مسح الرأس', 'مسح الرأس باليدين.', {
    'upperarm_l': [-1.2, 0.0, -0.45],
    'upperarm_r': [-1.2, 0.0, 0.45],
    'lowerarm_l': [-2.3, -0.2, 0.0],
    'lowerarm_r': [-2.3, 0.2, 0.0],
  }),
  _Pose('غسل القدمين', 'غسل القدمين إلى الكعبين، اليمنى أولًا.', {
    'spine_01': [0.35, 0.0, 0.0],
    'spine_02': [0.3, 0.0, 0.0],
    'spine_03': [0.25, 0.0, 0.0],
    'neck_01': [-0.2, 0.0, 0.0],
    'thigh_r': [-1.15, 0.0, 0.0],
    'calf_r': [1.5, 0.0, 0.0],
    'foot_r': [0.0, 0.0, 0.0],
    'upperarm_l': [-0.9, 0.0, 0.0],
    'lowerarm_l': [-0.4, 0.0, 0.0],
    'upperarm_r': [-0.5, 0.0, 0.2],
  }),
];

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> with SingleTickerProviderStateMixin {
  final Map<String, CharModel> _cache = {};
  CharModel? _model;
  String? _error;
  bool _woman = false;
  bool _wudu = false;
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  int _sel = 0;
  Map<String, List<double>> _from = const {};
  List<double> _fromHips = const [0.0, 0.0, 0.0];
  double _yaw = 0.45, _pitch = 0.12, _zoom = 1.0, _zoom0 = 1.0;

  List<_Pose> get _poses => _wudu ? _wuduPoses : _prayerPoses;
  String get _asset => 'assets/models/${_woman ? 'woman' : 'man'}_${_wudu ? 'wudu' : 'prayer'}.bin';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final path = _asset;
    try {
      var m = _cache[path];
      if (m == null) {
        m = CharModel.parse(await rootBundle.load(path));
        _cache[path] = m;
      }
      if (mounted && path == _asset) setState(() => _model = m);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر قراءة نموذج الشخصية.');
    }
  }

  static List<double> _lerp3(List<double> a, List<double> b, double t) =>
      [for (var i = 0; i < 3; i++) a[i] + (b[i] - a[i]) * t];

  // الوضعية الحالية = مزج الوضعية السابقة بالهدف حسب تقدّم الحركة
  (Map<String, List<double>>, List<double>) _blend() {
    final t = Curves.easeInOut.transform(_ctl.value);
    final to = _poses[_sel];
    const zero = [0.0, 0.0, 0.0];
    final keys = {..._from.keys, ...to.joints.keys};
    return (
      {for (final k in keys) k: _lerp3(_from[k] ?? zero, to.joints[k] ?? zero, t)},
      _lerp3(_fromHips, to.hips, t),
    );
  }

  void _choose(int i) {
    if (i == _sel && !_ctl.isAnimating) return;
    final cur = _blend();
    setState(() {
      _from = cur.$1;
      _fromHips = cur.$2;
      _sel = i;
    });
    _ctl.forward(from: 0);
  }

  void _setWoman(bool v) {
    if (v == _woman) return;
    setState(() {
      _woman = v;
      _model = null;
      _error = null;
    });
    _load();
  }

  void _setWudu(bool v) {
    if (v == _wudu) return;
    setState(() {
      _wudu = v;
      _sel = 0;
      _from = const {};
      _fromHips = const [0.0, 0.0, 0.0];
      _ctl.value = 1.0;
      _model = null;
      _error = null;
    });
    _load();
  }

  Widget _canvas(CharModel m) {
    return GestureDetector(
      onScaleStart: (_) => _zoom0 = _zoom,
      onScaleUpdate: (d) => setState(() {
        _yaw += d.focalPointDelta.dx * 0.01;
        _pitch = (_pitch + d.focalPointDelta.dy * 0.01).clamp(-0.2, 1.0);
        _zoom = (_zoom0 * d.scale).clamp(0.6, 3.0);
      }),
      child: ListenableBuilder(
        listenable: _ctl,
        builder: (context, _) {
          final cur = _blend();
          return CustomPaint(
            size: Size.infinite,
            painter: _CharPainter(m, cur.$1, cur.$2, _yaw, _pitch, _zoom),
          );
        },
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          selectedColor: AppColors.gold.withOpacity(0.28),
          labelStyle: TextStyle(color: selected ? AppColors.gold : AppColors.textLight),
          onSelected: (_) => onTap(),
        ),
      );

  Widget _viewBtn(String label, double yaw) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.gold,
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          onPressed: () => setState(() {
            _yaw = yaw;
            _pitch = 0.12;
            _zoom = 1.0;
          }),
          child: Text(label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final m = _model;
    final poses = _poses;
    return AppScaffold(
      title: 'الوضوء والصلاة (تجريبي)',
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Container(
                decoration: AppDecor.glass(),
                clipBehavior: Clip.antiAlias,
                child: m != null
                    ? _canvas(m)
                    : Center(
                        child: _error != null
                            ? Text(_error!, style: const TextStyle(color: AppColors.textMuted))
                            : const CircularProgressIndicator(color: AppColors.gold),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${poses[_sel].label}: ${poses[_sel].note}',
              style: const TextStyle(color: AppColors.goldSoft, fontSize: 15),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: poses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(poses[i].label),
                selected: _sel == i,
                selectedColor: AppColors.gold.withOpacity(0.28),
                labelStyle: TextStyle(color: _sel == i ? AppColors.gold : AppColors.textLight),
                onSelected: (_) => _choose(i),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Wrap(
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _chip('رجل', !_woman, () => _setWoman(false)),
                _chip('امرأة', _woman, () => _setWoman(true)),
                _chip('الوضوء', _wudu, () => _setWudu(true)),
                _chip('الصلاة', !_wudu, () => _setWudu(false)),
                _viewBtn('أمام', 0),
                _viewBtn('جانب', math.pi / 2),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Text(
              'نموذج تجريبي لاختبار العرض: الوضعيات تقريبية وليست مرجعًا للهيئة. '
              'اسحب للتدوير وبإصبعين للتكبير.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- الرسم: skinning على الهيكل ثم إسقاط المثلثات وترتيبها من الأبعد إلى الأقرب (خوارزمية الرسّام) ----

List<double> _mul3(List<double> a, List<double> b) {
  final r = List<double>.filled(9, 0);
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 3; j++) {
      r[i * 3 + j] = a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j];
    }
  }
  return r;
}

List<double> _rotX(double a) {
  final c = math.cos(a), s = math.sin(a);
  return [1, 0, 0, 0, c, -s, 0, s, c];
}

List<double> _rotY(double a) {
  final c = math.cos(a), s = math.sin(a);
  return [c, 0, s, 0, 1, 0, -s, 0, c];
}

List<double> _rotZ(double a) {
  final c = math.cos(a), s = math.sin(a);
  return [c, -s, 0, s, c, 0, 0, 0, 1];
}

List<double> _euler(List<double> e) => _mul3(_rotZ(e[2]), _mul3(_rotY(e[1]), _rotX(e[0])));

class _CharPainter extends CustomPainter {
  _CharPainter(this.model, this.joints, this.hips, this.yaw, this.pitch, this.zoom);

  final CharModel model;
  final Map<String, List<double>> joints;
  final List<double> hips;
  final double yaw, pitch, zoom;

  static const double _camDist = 6.0; // بُعد الكاميرا (إسقاط منظوري خفيف)
  static const double _targetY = 0.9; // مركز النظر

  @override
  void paint(Canvas canvas, Size size) {
    final m = model;
    final jn = m.names.length;
    // دوران كل مفصل D وموضعه T بعد الحركة (محاور العالم، بعد حركة الأب)
    final dm = List<List<double>>.filled(jn, const []);
    final tp = Float64List(jn * 3);
    for (var j = 0; j < jn; j++) {
      final name = m.names[j];
      var e = const <double>[1, 0, 0, 0, 1, 0, 0, 0, 1];
      final pose = joints[name];
      final base = _base[name];
      if (base != null) e = _euler(base);
      if (pose != null) e = _mul3(_euler(pose), e);
      final p = m.parent[j];
      if (p < 0) {
        dm[j] = e;
        for (var k = 0; k < 3; k++) {
          tp[j * 3 + k] = m.rest[j * 3 + k] + hips[k];
        }
      } else {
        final dp = dm[p];
        dm[j] = _mul3(e, dp);
        final ox = m.rest[j * 3] - m.rest[p * 3];
        final oy = m.rest[j * 3 + 1] - m.rest[p * 3 + 1];
        final oz = m.rest[j * 3 + 2] - m.rest[p * 3 + 2];
        tp[j * 3] = tp[p * 3] + dp[0] * ox + dp[1] * oy + dp[2] * oz;
        tp[j * 3 + 1] = tp[p * 3 + 1] + dp[3] * ox + dp[4] * oy + dp[5] * oz;
        tp[j * 3 + 2] = tp[p * 3 + 2] + dp[6] * ox + dp[7] * oy + dp[8] * oz;
      }
    }

    // مصفوفة العرض: دوران حول Y (yaw) ثم حول X (pitch)، حول نقطة النظر
    final view = _mul3(_rotX(pitch), _rotY(yaw));
    final scale = size.height / 2.3 * zoom;
    final f = scale * _camDist;
    final cx = size.width / 2, cy = size.height * 0.52;

    // أرضية دائرية خفيفة ومقدمة الشخصية (+Z) لتمييز الاتجاه عند التدوير
    Offset projectPoint(double x, double y, double z) {
      final dy = y - _targetY;
      final vx = view[0] * x + view[1] * dy + view[2] * z;
      final vy = view[3] * x + view[4] * dy + view[5] * z;
      final vz = view[6] * x + view[7] * dy + view[8] * z;
      final s = f / (_camDist - vz);
      return Offset(cx + vx * s, cy - vy * s);
    }

    final ground = Path();
    for (var k = 0; k < 40; k++) {
      final a = k / 40 * 2 * math.pi;
      final p = projectPoint(0.8 * math.cos(a), 0, 0.8 * math.sin(a));
      k == 0 ? ground.moveTo(p.dx, p.dy) : ground.lineTo(p.dx, p.dy);
    }
    ground.close();
    canvas.drawPath(ground, Paint()..color = const Color(0x22FFFFFF));
    canvas.drawPath(
      ground,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x55FFFFFF),
    );
    canvas.drawCircle(projectPoint(0, 0, 0.8), 4, Paint()..color = AppColors.gold);

    // skinning ثم تحويل الرؤوس إلى فضاء الكاميرا
    final n = m.vertexCount;
    final vx = Float64List(n), vy = Float64List(n), vz = Float64List(n);
    for (var v = 0; v < n; v++) {
      final x = m.pos[v * 3], y = m.pos[v * 3 + 1], z = m.pos[v * 3 + 2];
      var ax = 0.0, ay = 0.0, az = 0.0;
      for (var k = 0; k < 4; k++) {
        final w = m.wt[v * 4 + k];
        if (w == 0) continue;
        final j = m.ji[v * 4 + k];
        final d = dm[j];
        final px = x - m.rest[j * 3], py = y - m.rest[j * 3 + 1], pz = z - m.rest[j * 3 + 2];
        final wf = w / 255.0;
        ax += wf * (d[0] * px + d[1] * py + d[2] * pz + tp[j * 3]);
        ay += wf * (d[3] * px + d[4] * py + d[5] * pz + tp[j * 3 + 1]);
        az += wf * (d[6] * px + d[7] * py + d[8] * pz + tp[j * 3 + 2]);
      }
      final dy = ay - _targetY;
      vx[v] = view[0] * ax + view[1] * dy + view[2] * az;
      vy[v] = view[3] * ax + view[4] * dy + view[5] * az;
      vz[v] = view[6] * ax + view[7] * dy + view[8] * az;
    }

    // المثلثات: إخفاء الخلفية، إضاءة، ترتيب بالعمق
    final maxTris = m.triangleCount;
    final order = Int32List(maxTris);
    final depth = Float64List(maxTris);
    final shade = Float64List(maxTris);
    var count = 0;
    final I = m.idx;
    for (var t = 0; t < maxTris; t++) {
      final a = I[t * 3], b = I[t * 3 + 1], c = I[t * 3 + 2];
      final ux = vx[b] - vx[a], uy = vy[b] - vy[a], uz = vz[b] - vz[a];
      final wx = vx[c] - vx[a], wy = vy[c] - vy[a], wz = vz[c] - vz[a];
      final nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx;
      final ln = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (ln == 0 || nz <= 0) continue; // وجه خلفي
      final d = (nx * 0.35 + ny * 0.55 + nz * 0.76) / ln;
      shade[t] = 0.45 + 0.55 * (d < 0 ? 0 : d);
      depth[t] = (vz[a] + vz[b] + vz[c]) / 3;
      order[count++] = t;
    }
    if (count == 0) return;
    final sorted = order.sublist(0, count).toList()..sort((p, q) => depth[p].compareTo(depth[q])); // الأبعد أولًا

    final outPos = Float32List(count * 6);
    final outCol = Int32List(count * 3);
    for (var k = 0; k < count; k++) {
      final t = sorted[k];
      final s = shade[t];
      for (var q = 0; q < 3; q++) {
        final v = I[t * 3 + q];
        final sc = f / (_camDist - vz[v]);
        outPos[k * 6 + q * 2] = cx + vx[v] * sc;
        outPos[k * 6 + q * 2 + 1] = cy - vy[v] * sc;
        final r = (m.col[v * 3] * s).round().clamp(0, 255).toInt();
        final g = (m.col[v * 3 + 1] * s).round().clamp(0, 255).toInt();
        final bl = (m.col[v * 3 + 2] * s).round().clamp(0, 255).toInt();
        outCol[k * 3 + q] = 0xFF000000 | (r << 16) | (g << 8) | bl;
      }
    }
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, outPos, colors: outCol),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) => true;
}
