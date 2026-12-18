// دليل الوضوء والصلاة (تجريبي): عرض الدمية المؤقتة بالسحب والتكبير مع وضعيات متحركة.
// رسم برمجي كامل بلغة Dart (CustomPainter + drawVertices): بلا ويب ولا إنترنت ولا إذن إضافي.
// الدمية أجزاء صلبة ذات مفاصل مسمّاة؛ الوضعيات زوايا إضافية (راديان: x,y,z) فوق دوران كل مفصل.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'service_glb.dart';
import 'theme_app.dart';

class _Pose {
  const _Pose(this.label, this.note, this.joints, {this.hips = const [0.0, 0.0, 0.0]});

  final String label;
  final String note;
  final Map<String, List<double>> joints;
  final List<double> hips; // إزاحة إضافية لجذر الدمية (الحوض)
}

const List<_Pose> _poses = [
  _Pose('الوقوف', 'الوقفة المعتدلة.', {}),
  _Pose('التكبير', 'رفع اليدين عند تكبيرة الإحرام.', {
    'UpperArm_L': [-0.7, 0.0, 0.0],
    'UpperArm_R': [-0.7, 0.0, 0.0],
    'LowerArm_L': [-1.9, 0.0, 0.0],
    'LowerArm_R': [-1.9, 0.0, 0.0],
  }),
  _Pose('القيام', 'وضع اليدين على الصدر.', {
    'UpperArm_L': [-0.45, 0.0, -0.55],
    'UpperArm_R': [-0.45, 0.0, 0.55],
    'LowerArm_L': [-2.0, -0.9, 0.0],
    'LowerArm_R': [-2.0, 0.9, 0.0],
  }),
  _Pose('الركوع', 'الانحناء ووضع اليدين على الركبتين.', {
    'Spine': [0.85, 0.0, 0.0],
    'Chest': [0.7, 0.0, 0.0],
    'Neck': [-0.45, 0.0, 0.0],
    'UpperArm_L': [-1.5, 0.0, -0.2],
    'UpperArm_R': [-1.5, 0.0, 0.2],
  }),
  _Pose(
    'السجود',
    'الجبهة واليدان والركبتان على الأرض.',
    {
      'Spine': [1.2, 0.0, 0.0],
      'Chest': [0.9, 0.0, 0.0],
      'Neck': [-0.7, 0.0, 0.0],
      'UpperLeg_L': [-0.25, 0.0, 0.0],
      'UpperLeg_R': [-0.25, 0.0, 0.0],
      'LowerLeg_L': [1.82, 0.0, 0.0],
      'LowerLeg_R': [1.82, 0.0, 0.0],
      'Foot_L': [-0.2, 0.0, 0.0],
      'Foot_R': [-0.2, 0.0, 0.0],
      'UpperArm_L': [-3.2, 0.0, -0.1],
      'UpperArm_R': [-3.2, 0.0, 0.1],
    },
    hips: [0.0, -0.5, 0.15],
  ),
  _Pose(
    'الجلوس',
    'الجلوس على القدمين.',
    {
      'UpperLeg_L': [-1.2, 0.0, 0.0],
      'UpperLeg_R': [-1.2, 0.0, 0.0],
      'LowerLeg_L': [2.6, 0.0, 0.0],
      'LowerLeg_R': [2.6, 0.0, 0.0],
      'UpperArm_L': [-0.5, 0.0, 0.0],
      'UpperArm_R': [-0.5, 0.0, 0.0],
      'LowerArm_L': [-0.7, 0.0, 0.0],
      'LowerArm_R': [-0.7, 0.0, 0.0],
    },
    hips: [0.0, -0.68, -0.25],
  ),
];

class MannequinScreen extends StatefulWidget {
  const MannequinScreen({super.key});

  @override
  State<MannequinScreen> createState() => _MannequinScreenState();
}

class _MannequinScreenState extends State<MannequinScreen> with SingleTickerProviderStateMixin {
  GlbModel? _model;
  String? _error;
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  int _sel = 0;
  Map<String, List<double>> _from = const {};
  List<double> _fromHips = const [0.0, 0.0, 0.0];
  double _yaw = 0.45, _pitch = 0.12, _zoom = 1.0, _zoom0 = 1.0;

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
    try {
      final d = await rootBundle.load('assets/models/mannequin_placeholder.glb');
      final m = GlbModel.parse(d);
      if (mounted) setState(() => _model = m);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر قراءة نموذج الدمية.');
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

  Widget _canvas(GlbModel m) {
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
            painter: _ManPainter(m, cur.$1, cur.$2, _yaw, _pitch, _zoom),
          );
        },
      ),
    );
  }

  Widget _viewBtn(String label, double yaw) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 8),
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
              '${_poses[_sel].label}: ${_poses[_sel].note}',
              style: const TextStyle(color: AppColors.goldSoft, fontSize: 15),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _poses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_poses[i].label),
                selected: _sel == i,
                selectedColor: AppColors.gold.withOpacity(0.28),
                labelStyle: TextStyle(color: _sel == i ? AppColors.gold : AppColors.textLight),
                onSelected: (_) => _choose(i),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('الزاوية:', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                _viewBtn('أمام', 0),
                _viewBtn('جانب', math.pi / 2),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Text(
              'نموذج تجريبي لاختبار العرض: الدمية مؤقتة والوضعيات تقريبية وليست مرجعًا للهيئة. '
              'اسحب للتدوير وبإصبعين للتكبير.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- الرسم: تحويلات العقد ثم إسقاط المثلثات وترتيبها من الأبعد إلى الأقرب (خوارزمية الرسّام) ----

List<double> _quatMat(List<double> q) {
  final x = q[0], y = q[1], z = q[2], w = q[3];
  return [
    1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
    2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
    2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y),
  ];
}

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

class _ManPainter extends CustomPainter {
  _ManPainter(this.model, this.joints, this.hips, this.yaw, this.pitch, this.zoom);

  final GlbModel model;
  final Map<String, List<double>> joints;
  final List<double> hips;
  final double yaw, pitch, zoom;

  static const double _camDist = 6.0; // بُعد الكاميرا (إسقاط منظوري خفيف)
  static const double _targetY = 0.9; // مركز النظر (منتصف ارتفاع الدمية تقريبًا)

  @override
  void paint(Canvas canvas, Size size) {
    final nodes = model.nodes;
    final n = nodes.length;
    final rot = List<List<double>>.filled(n, const []);
    final pos = List<List<double>>.filled(n, const []);

    void walk(int i, List<double>? pr, List<double>? pp) {
      final nd = nodes[i];
      var local = _quatMat(nd.q);
      final e = joints[nd.name];
      if (e != null) local = _mul3(local, _mul3(_rotZ(e[2]), _mul3(_rotY(e[1]), _rotX(e[0]))));
      var tx = nd.t[0], ty = nd.t[1], tz = nd.t[2];
      if (pr == null) {
        tx += hips[0];
        ty += hips[1];
        tz += hips[2];
        rot[i] = local;
        pos[i] = [tx, ty, tz];
      } else {
        final p0 = pp!;
        rot[i] = _mul3(pr, local);
        pos[i] = [
          pr[0] * tx + pr[1] * ty + pr[2] * tz + p0[0],
          pr[3] * tx + pr[4] * ty + pr[5] * tz + p0[1],
          pr[6] * tx + pr[7] * ty + pr[8] * tz + p0[2],
        ];
      }
      for (final c in nd.children) {
        walk(c, rot[i], pos[i]);
      }
    }

    for (var i = 0; i < n; i++) {
      if (nodes[i].parent < 0) walk(i, null, null);
    }

    // مصفوفة العرض: دوران حول Y (yaw) ثم حول X (pitch)، حول نقطة النظر
    final view = _mul3(_rotX(pitch), _rotY(yaw));
    List<double> toView(double x, double y, double z) {
      final dy = y - _targetY;
      return [
        view[0] * x + view[1] * dy + view[2] * z,
        view[3] * x + view[4] * dy + view[5] * z,
        view[6] * x + view[7] * dy + view[8] * z,
      ];
    }

    final base = size.height / 2.3 * zoom;
    final f = base * _camDist;
    final cx = size.width / 2, cy = size.height * 0.52;
    Offset project(List<double> v) {
      final s = f / (_camDist - v[2]);
      return Offset(cx + v[0] * s, cy - v[1] * s);
    }

    // أرضية دائرية خفيفة ومقدمة الدمية (+Z) لتمييز الاتجاه عند التدوير
    final ground = Path();
    for (var k = 0; k < 40; k++) {
      final a = k / 40 * 2 * math.pi;
      final p = project(toView(0.8 * math.cos(a), 0, 0.8 * math.sin(a)));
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
    final front = project(toView(0, 0, 0.8));
    canvas.drawCircle(front, 4, Paint()..color = AppColors.gold);

    // المثلثات
    final maxTris = model.triangleCount;
    final scr = Float32List(maxTris * 6);
    final depth = Float64List(maxTris);
    final shade = Float64List(maxTris);
    var count = 0;
    for (var i = 0; i < n; i++) {
      final nd = nodes[i];
      if (nd.mesh < 0) continue;
      final mesh = model.meshes[nd.mesh];
      final P = mesh.positions, I = mesh.indices;
      final m = _mul3(view, rot[i]);
      final o = toView(pos[i][0], pos[i][1], pos[i][2]);
      final nv = P.length ~/ 3;
      final vx = Float64List(nv), vy = Float64List(nv), vz = Float64List(nv);
      for (var v = 0; v < nv; v++) {
        final x = P[v * 3], y = P[v * 3 + 1], z = P[v * 3 + 2];
        vx[v] = m[0] * x + m[1] * y + m[2] * z + o[0];
        vy[v] = m[3] * x + m[4] * y + m[5] * z + o[1];
        vz[v] = m[6] * x + m[7] * y + m[8] * z + o[2];
      }
      for (var k = 0; k + 2 < I.length; k += 3) {
        final a = I[k], b = I[k + 1], c = I[k + 2];
        final ux = vx[b] - vx[a], uy = vy[b] - vy[a], uz = vz[b] - vz[a];
        final wx = vx[c] - vx[a], wy = vy[c] - vy[a], wz = vz[c] - vz[a];
        final nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx;
        final ln = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (ln == 0 || nz <= 0) continue; // وجه خلفي
        // إضاءة من أعلى اليمين الأمامي (في فضاء الكاميرا)
        final d = (nx * 0.35 + ny * 0.55 + nz * 0.76) / ln;
        shade[count] = 0.42 + 0.58 * (d < 0 ? 0 : d);
        depth[count] = (vz[a] + vz[b] + vz[c]) / 3;
        final sa = f / (_camDist - vz[a]), sb = f / (_camDist - vz[b]), sc = f / (_camDist - vz[c]);
        final j = count * 6;
        scr[j] = cx + vx[a] * sa;
        scr[j + 1] = cy - vy[a] * sa;
        scr[j + 2] = cx + vx[b] * sb;
        scr[j + 3] = cy - vy[b] * sb;
        scr[j + 4] = cx + vx[c] * sc;
        scr[j + 5] = cy - vy[c] * sc;
        count++;
      }
    }
    if (count == 0) return;

    final order = List<int>.generate(count, (i) => i)
      ..sort((a, b) => depth[a].compareTo(depth[b])); // الأبعد أولًا
    final outPos = Float32List(count * 6);
    final outCol = Int32List(count * 3);
    final bc = model.baseColor;
    for (var k = 0; k < count; k++) {
      final t = order[k];
      for (var q = 0; q < 6; q++) {
        outPos[k * 6 + q] = scr[t * 6 + q];
      }
      final s = shade[t];
      final r = (bc[0] * s * 255).round().clamp(0, 255).toInt();
      final g = (bc[1] * s * 255).round().clamp(0, 255).toInt();
      final b = (bc[2] * s * 255).round().clamp(0, 255).toInt();
      final argb = 0xFF000000 | (r << 16) | (g << 8) | b;
      outCol[k * 3] = argb;
      outCol[k * 3 + 1] = argb;
      outCol[k * 3 + 2] = argb;
    }
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, outPos, colors: outCol),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(covariant _ManPainter old) => true;
}
