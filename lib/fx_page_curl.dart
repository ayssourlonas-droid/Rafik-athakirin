// التواء الصفحة: لقطة مؤقتة للصفحة تُرسم بشيدر يلفّها كأسطوانة ويكشف ما تحتها.
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// يحمّل الشيدر؛ يعيد null عند أي فشل (فيرجع المصحف للتقليب البسيط دون انهيار).
Future<ui.FragmentShader?> loadCurlShader() async {
  try {
    final program = await ui.FragmentProgram.fromAsset('assets/shaders/page_curl.frag');
    return program.fragmentShader();
  } catch (_) {
    return null;
  }
}

class CurlPainter extends CustomPainter {
  CurlPainter({
    required this.shader,
    required this.image,
    required this.progress,
    required this.dir,
    this.tilt = 0,
    this.seed = 0,
  });

  final ui.FragmentShader shader;
  final ui.Image image;

  /// 0 = مسطّحة، 1 = انقلبت كاملة
  final double progress;

  /// +1 الصفحة التالية (تبدأ الثنية من اليسار)، -1 السابقة (من اليمين)
  final double dir;

  /// ميل خط الثنية: موجب = الطرف العلوي يسبق (الإصبع في الأعلى)، سالب = السفلي يسبق
  final double tilt;

  /// بذرة عشوائية (0..1) تتغيّر مع كل تقليبة فيختلف تموّج الورقة وارتجافها
  final double seed;

  @override
  void paint(Canvas canvas, Size size) {
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, progress);
    shader.setFloat(3, dir);
    shader.setFloat(4, 0.11); // نصف قطر الثنية
    shader.setFloat(5, 0.96); // لون ظهر الورقة (أحمر)
    shader.setFloat(6, 0.93); // أخضر
    shader.setFloat(7, 0.84); // أزرق
    shader.setFloat(8, tilt);
    shader.setFloat(9, seed);
    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant CurlPainter old) =>
      old.progress != progress ||
      old.image != image ||
      old.dir != dir ||
      old.tilt != tilt ||
      old.seed != seed;
}
