// وضع "الصفحة" المتصلة: نص السورة كاملًا متدفقًا على ورقة بلون المصحف وحبره،
// ورقم كل آية ملاصق للنص.
import 'package:flutter/material.dart';

import 'data_repo.dart';
import 'theme_app.dart';

class AyahFlowView extends StatefulWidget {
  const AyahFlowView({super.key, required this.surah, this.initialAyah});

  final Surah surah;

  /// آية يبدأ العرض قريبًا منها (تقريبًا بنسبة عدد الحروف قبلها).
  final int? initialAyah;

  @override
  State<AyahFlowView> createState() => _AyahFlowViewState();
}

class _AyahFlowViewState extends State<AyahFlowView> {
  final ScrollController _ctl = ScrollController();

  @override
  void initState() {
    super.initState();
    final a = widget.initialAyah;
    if (a != null && a > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_ctl.hasClients) return;
        final ayahs = widget.surah.ayahs;
        var before = 0;
        var total = 0;
        for (var i = 0; i < ayahs.length; i++) {
          final n = ayahs[i].length + 6;
          if (i < a - 1) before += n;
          total += n;
        }
        if (total == 0) return;
        final max = _ctl.position.maxScrollExtent;
        _ctl.jumpTo((max * before / total).clamp(0.0, max).toDouble());
      });
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    final spans = <InlineSpan>[];
    for (var i = 0; i < surah.ayahs.length; i++) {
      spans.add(TextSpan(text: '${surah.ayahs[i]} '));
      spans.add(TextSpan(
        text: '﴿${arDigits(i + 1)}﴾ ',
        style: const TextStyle(color: AppColors.inkGold, fontSize: 22),
      ));
    }
    return SingleChildScrollView(
      controller: _ctl,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
        // نفس ورقة المصحف: لون كريمي وإطار بلون حافة الورق
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.paperEdge, width: 2),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inkGold),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '﴾ سورة ${surah.ar} ﴿',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppText.quranFont,
                  color: AppColors.inkGold,
                  fontSize: 22,
                  height: 1.5,
                  letterSpacing: 0,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (surah.hasBasmalaHeader)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  Repo.basmala,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppText.quranFont,
                    fontSize: 28,
                    height: 1.8,
                    letterSpacing: 0,
                    color: AppColors.inkGold,
                  ),
                ),
              ),
            Text.rich(
              TextSpan(children: spans),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: AppText.quranFont,
                fontSize: 28,
                height: 2.1,
                letterSpacing: 0,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
