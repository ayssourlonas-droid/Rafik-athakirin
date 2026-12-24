// الهوية البصرية المركزية — كل الألوان والأنماط من مكان واحد (منقولة من app_theme.gd).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class AppColors {
  // اللوحة مستخلصة من أيقونات الواجهة (قِيست ألوانها): تيل عميق في الخلفية، وسيان متوهج على الحواف.
  static const Color bgDeep = Color(0xFF001B1A);
  static const Color bgMid = Color(0xFF012223);
  static const Color bgLight = Color(0xFF013537);
  static const Color tealRim = Color(0xFF025152); // حافة التيل في الأيقونات
  static const Color tealGlow = Color(0xFF1B9A98); // توهج التيل

  // اللون المميِّز (العناوين والأيقونات والحدود النشطة): سيان حواف الأيقونات.
  // بقيت أسماء gold/goldSoft/goldGlow حتى لا يتغيّر باقي الكود، لكن قيمها الآن تيل/سيان.
  static const Color gold = Color(0xFF2BD9DC);
  static const Color goldSoft = Color(0xFF9FF0EA);
  static const Color goldGlow = Color(0x592BD9DC);
  static const Color sand = Color(0xFF8CC7C4); // نص ثانوي على البطاقات

  static const Color cardBg = Color(0x99013537);
  static const Color cardBorder = Color(0x6615AFB3);

  static const Color textLight = Color(0xFFE6FAF8);
  static const Color textMuted = Color(0xB39FB8B4);

  // ورقة المصحف
  static const Color paper = Color(0xFFF5EDD6);
  static const Color paperEdge = Color(0xFFE0D1A8);
  static const Color ink = Color(0xFF1F1A14);
  static const Color inkGold = Color(0xFF8C611A);

  // العلامات المرجعية
  static const Color bookmarkRed = Color(0xFFD94040);
  static const Color bookmarkBlue = Color(0xFF4080E6);

  // اقتباس قرآني داخل التفسير
  static const Color quoteGreen = Color(0xFF7FD99A);
}

class AppText {
  /// خطا المصحف الرسميان لمجمع الملك فهد: حفص (مصحف المدينة) وورش. ترميز كل نص خاص بخطه، فلا يُخلط.
  static const String hafsFont = 'UthmanicHafs';
  static const String warshFont = 'UthmanicWarsh';

  /// الرواية المعروضة الآن (يضبطها Repo.applyRiwaya بعد نجاح تبديل النص): false حفص، true ورش.
  static bool warsh = false;

  /// خط نص الآيات بحسب الرواية. لعناوين السور وما يُنقل من التفسير استعمل [hafsFont] ثابتًا.
  static String get quranFont => warsh ? warshFont : hafsFont;
}

/// أيقونات الواجهة (صور WebP في assets/images) لتُستعمل في مواضعها بدل أيقونات المواد.
class AppIcons {
  static Widget _img(String name, double size) => Image.asset(
        'assets/images/$name.webp',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
      );

  static Widget settings({double size = 32}) => _img('a1a', size);
  static Widget bell({double size = 30}) => _img('ic_bell', size);
  static Widget log({double size = 30}) => _img('ic_log', size);
  static Widget sounds({double size = 30}) => _img('ic_sounds', size);
  static Widget vibrate({double size = 30}) => _img('ic_vibrate', size);
  static Widget sound({required bool on, double size = 30}) =>
      _img(on ? 'ic_sound_on' : 'ic_sound_off', size);

  /// يُخفِت أيقونة حالتها «معطّلة» دون تغيير شكلها.
  static Widget dimmed(Widget child, {required bool dim}) =>
      dim ? Opacity(opacity: 0.45, child: child) : child;

  static Widget copy({double size = 34}) => _img('ic_copy', size);
  static Widget search({double size = 24}) => _img('ic_search', size);
  static Widget location({double size = 24}) => _img('ic_location', size);

  /// أيقونة البحث داخل حقل نص (prefixIcon) بحشوة تناسب ارتفاع الحقل.
  static Widget searchPrefix() =>
      Padding(padding: const EdgeInsets.all(10), child: search(size: 24));
}

class AppDecor {
  /// ورقة بلون المصحف وإطاره مع ظل خفيف (بطاقات الأذكار وغيرها).
  static BoxDecoration paper({double radius = 14}) => BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.paperEdge, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      );

  /// بطاقة بحواف مستمرة ناعمة (squircle) كأيقونات الواجهة: تدرّج تيل خفيف، وحد ذهبي رفيع، وظل عميق.
  static ShapeDecoration glass({
    bool glow = false,
    double radius = 26,
    Color? borderColor,
    double borderWidth = 1,
  }) {
    return ShapeDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xB3025152), Color(0xB3012A2C)],
      ),
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor ?? AppColors.cardBorder, width: borderWidth),
      ),
      shadows: [
        const BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 6)),
        if (glow) const BoxShadow(color: AppColors.goldGlow, blurRadius: 16),
      ],
    );
  }
}

/// زخرفة نجمية هندسية (مربعان متداخلان بزاوية ٤٥° = نجمة ثمانية) تُرسم مرة واحدة بالكود.
/// خطوطها بلون سيان الأيقونات وتتلاشى بالبعد عن بؤرة ضوء أعلى الشاشة (عمق وتركيز)،
/// وفي مراكز النجوم نقاط صغيرة، وفي بعضها بريق رباعي يوحي بلمعان النجوم.
class _StarPatternPainter extends CustomPainter {
  const _StarPatternPainter();

  static const Color _line = Color(0xFF3FD9D9);
  static const Color _spark = Color(0xFFBFFFFB);

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 92.0;
    const a = cell * 0.27; // نصف ضلع المربع
    const d = a * 1.4142; // نصف قطر الماسة
    final focus = Offset(size.width * 0.5, size.height * 0.16);
    final reach = size.longestSide * 0.85;

    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / (cell * 0.5)).ceil() + 1;

    final squares = Path();
    final diamonds = Path();
    final sparks = Path();
    final centers = <Offset>[];
    final sparkAt = <Offset>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cx = c * cell + (r.isOdd ? cell / 2 : 0);
        final cy = r * cell * 0.5;
        squares.addRect(Rect.fromLTRB(cx - a, cy - a, cx + a, cy + a));
        diamonds
          ..moveTo(cx, cy - d)
          ..lineTo(cx + d, cy)
          ..lineTo(cx, cy + d)
          ..lineTo(cx - d, cy)
          ..close();
        centers.add(Offset(cx, cy));
        if (((r * 73856093) ^ (c * 19349663)) % 11 == 0) {
          sparkAt.add(Offset(cx, cy));
          const s = 6.5;
          sparks
            ..moveTo(cx, cy - s)
            ..quadraticBezierTo(cx, cy, cx + s, cy)
            ..quadraticBezierTo(cx, cy, cx, cy + s)
            ..quadraticBezierTo(cx, cy, cx - s, cy)
            ..quadraticBezierTo(cx, cy, cx, cy - s)
            ..close();
        }
      }
    }

    // الخطوط: أوضح قرب البؤرة وتخفت نحو الأطراف
    final fade = ui.Gradient.radial(
      focus,
      reach,
      [
        _line.withValues(alpha: 0.17),
        _line.withValues(alpha: 0.08),
        _line.withValues(alpha: 0.035),
      ],
      const [0.0, 0.5, 1.0],
    );
    canvas.drawPath(
      squares,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round
        ..shader = fade,
    );
    // الماسة أسمك قليلًا فيبرز شكل النجمة الثمانية
    canvas.drawPath(
      diamonds,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round
        ..shader = fade,
    );

    double nearness(Offset p) => 1.0 - ((p - focus).distance / reach).clamp(0.0, 1.0).toDouble();

    // نقاط مراكز النجوم
    final dot = Paint();
    for (final p in centers) {
      dot.color = _line.withValues(alpha: 0.05 + 0.22 * nearness(p));
      canvas.drawCircle(p, 1.4, dot);
    }

    // لمعان بعض النجوم: هالة ناعمة + نجمة رباعية
    final halo = Paint();
    for (final p in sparkAt) {
      final k = nearness(p);
      halo.color = _line.withValues(alpha: 0.03 + 0.07 * k);
      canvas.drawCircle(p, 11, halo);
    }
    canvas.drawPath(sparks, Paint()..color = _spark.withValues(alpha: 0.30));
  }

  @override
  bool shouldRepaint(_StarPatternPainter old) => false;
}

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.3),
          radius: 1.25,
          colors: [AppColors.bgLight, AppColors.bgMid, AppColors.bgDeep],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // توهج سيان خافت من الأعلى، كتوهج حواف الأيقونات
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -1.1),
                  radius: 0.95,
                  colors: [Color(0x3315AFB3), Color(0x0015AFB3)],
                ),
              ),
            ),
          ),
          const IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _StarPatternPainter())),
          ),
          child,
        ],
      ),
    );
  }
}

/// شريط تبديل بين أجزاء قسم واحد: الجزء المختار بلون مميِّز، ونقطة صغيرة اختيارية على جزء مقترح [hint].
class SectionTabs extends StatelessWidget {
  const SectionTabs({
    super.key,
    required this.labels,
    required this.current,
    required this.onSelect,
    this.hint,
  });

  final List<String> labels;
  final int current;
  final ValueChanged<int> onSelect;
  final int? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.all(4),
      decoration: AppDecor.glass(radius: 22),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) Expanded(child: _chip(i)),
        ],
      ),
    );
  }

  Widget _chip(int i) {
    final selected = i == current;
    return Material(
      color: selected ? AppColors.gold : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: selected ? null : () => onSelect(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: selected ? AppColors.bgDeep : AppColors.textLight,
                  ),
                ),
                if (hint == i && !selected) ...[
                  const SizedBox(width: 5),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.leading,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  /// عنصر بداية الشريط العلوي (يمين الشاشة في العربية)؛ إن غاب بقي السلوك الافتراضي.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      appBar: AppBar(title: Text(title), leading: leading, actions: actions),
      body: AppBackground(child: SafeArea(top: false, child: body)),
    );
  }
}

ThemeData buildAppTheme({String? fontFamily}) {
  final base = ThemeData(
    fontFamily: fontFamily,
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bgDeep,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.gold,
      brightness: Brightness.dark,
    ).copyWith(primary: AppColors.gold, surface: AppColors.bgMid),
  );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bgDeep,
      foregroundColor: AppColors.gold,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: AppColors.gold,
      ),
      shape: const Border(bottom: BorderSide(color: AppColors.cardBorder)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        // التطبيق لأندرويد فقط. أُزيل مُنشئ iOS لأن CupertinoPageTransitionsBuilder
        // لم يعد يُصدَّر من material.dart في Flutter 3.50 (فشل البناء: Method not found).
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}
