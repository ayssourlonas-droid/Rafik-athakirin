// «الأذكار والمسبحة»: قسم واحد بشريط تبديل واحد (المسبحة | الصباح | المساء | النوم) يظهر في أعلى كل
// شاشاته، فينتقل المستخدم بين العدّ الحر والأذكار المأثورة بلمسة ودون شاشة وسيطة. يُفتح القسم
// من الرئيسية على آخر جزء استُعمل، وأول مرة على الأذكار الأنسب لساعة الهاتف.
import 'package:flutter/material.dart';

import 'data_bookmarks.dart';
import 'screen_adhkar.dart';
import 'screen_tasbih.dart';
import 'theme_app.dart';

const List<String> _kTabLabels = ['المسبحة', 'الصباح', 'المساء', 'النوم'];
const List<String> _kAdhkarIds = ['morning', 'evening', 'sleep'];

/// رقم جزء الأذكار الأنسب الآن (١ صباح، ٢ مساء، ٣ نوم) بحسب ساعة الهاتف تقريبًا.
int suggestedDhikrTab() {
  final h = DateTime.now().hour;
  if (h >= 3 && h < 12) return 1;
  if (h >= 12 && h < 21) return 2;
  return 3;
}

/// رقم الجزء لقسم أذكار معيّن.
int dhikrTabOfCategory(String id) {
  final k = _kAdhkarIds.indexOf(id);
  return k < 0 ? 1 : k + 1;
}

/// المسار إلى جزء من القسم (٠ مسبحة، ١–٣ أذكار) بانتقال تلاشٍ قصير ليبدو التبديل داخل شاشة واحدة.
Route<void> dhikrRoute(int tab) {
  Bookmarks.i.setLastDhikrTab(tab);
  final Widget screen =
      tab == 0 ? const TasbihScreen() : AdhkarReaderScreen(categoryId: _kAdhkarIds[tab - 1]);
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 160),
    reverseTransitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, __, ___) => screen,
    transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
  );
}

/// يفتح القسم من الرئيسية على آخر جزء استُعمل.
void openDhikr(BuildContext context) {
  final last = Bookmarks.i.lastDhikrTab;
  final tab = (last >= 0 && last < _kTabLabels.length) ? last : suggestedDhikrTab();
  Navigator.of(context).push(dhikrRoute(tab));
}

/// شريط التبديل بين أجزاء القسم؛ [current] هو الجزء المعروض الآن.
class DhikrSwitcher extends StatelessWidget {
  const DhikrSwitcher({super.key, required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    return SectionTabs(
      labels: _kTabLabels,
      current: current,
      hint: suggestedDhikrTab(), // نقطة على الأذكار الأنسب لوقت اليوم
      onSelect: (i) => Navigator.of(context).pushReplacement(dhikrRoute(i)),
    );
  }
}
