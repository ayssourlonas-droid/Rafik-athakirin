// قارئ الأذكار (الصباح أو المساء أو النوم): كل ذكر على ورقة بلون المصحف مع عدّاد تكراره،
// والتقدّم محفوظ لليوم، وبعد إتمام ذكر ينتقل العرض إلى التالي. الأقسام الثلاثة أجزاء في شريط
// «الأذكار والمسبحة» (screen_dhikr.dart).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'data_adhkar.dart';
import 'data_repo.dart' show arDigits;
import 'screen_dhikr.dart';
import 'theme_app.dart';

class AdhkarReaderScreen extends StatefulWidget {
  const AdhkarReaderScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  State<AdhkarReaderScreen> createState() => _AdhkarReaderScreenState();
}

class _AdhkarReaderScreenState extends State<AdhkarReaderScreen> {
  final ItemScrollController _scroll = ItemScrollController();

  @override
  void initState() {
    super.initState();
    Adhkar.i.ensureLoaded();
  }

  void _tap(DhikrCategory cat, int i) {
    final a = Adhkar.i;
    final before = a.doneOf(cat.id, i);
    a.tap(cat.id, i);
    if (before + 1 >= cat.items[i].count) {
      HapticFeedback.mediumImpact();
      final next = a.nextPending(cat.id, from: i);
      if (next != null && _scroll.isAttached) {
        _scroll.scrollTo(
          index: next,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          alignment: 0.02,
        );
      }
    } else {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _confirmReset(DhikrCategory cat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة العدّ'),
        content: Text('تصفير عدّاد «${cat.title}» لهذا اليوم؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تصفير')),
        ],
      ),
    );
    if (ok == true) Adhkar.i.resetCategory(cat.id);
  }

  /// عنوان القسم وتقدّم اليوم فيه.
  Widget _progress(DhikrCategory cat) {
    final done = Adhkar.i.completed(cat.id);
    final total = cat.items.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
      child: Column(
        children: [
          Row(
            children: [
              Text(cat.title,
                  style: const TextStyle(
                      color: AppColors.textLight, fontSize: 17, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('اليوم: ${arDigits(done)} من ${arDigits(total)}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 5,
              backgroundColor: AppColors.bgMid,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(DhikrCategory cat, bool allDone) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        children: [
          if (allDone)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: AppDecor.glass(glow: true, radius: 24),
              child: Column(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.gold, size: 32),
                  const SizedBox(height: 6),
                  Text('أتممتَ ${cat.title}',
                      style: const TextStyle(
                          color: AppColors.textLight, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('تقبّل الله منك',
                      style: TextStyle(color: AppColors.goldSoft, fontSize: 15)),
                ],
              ),
            ),
          const Text(
            'النصوص من «حصن المسلم» (مفتوحة المصدر)، قورنت بين مصادر مستقلة قبل اعتمادها.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Adhkar.i,
      builder: (context, _) {
        final cat = Adhkar.i.byId(widget.categoryId);
        if (cat == null) {
          return const AppScaffold(
            title: 'الأذكار',
            body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
          );
        }
        final allDone = Adhkar.i.completed(cat.id) >= cat.items.length;
        return AppScaffold(
          title: 'الأذكار',
          actions: [
            IconButton(
              tooltip: 'إعادة العدّ',
              icon: const Icon(Icons.restart_alt, color: AppColors.gold),
              onPressed: () => _confirmReset(cat),
            ),
          ],
          body: Column(
            children: [
              DhikrSwitcher(current: dhikrTabOfCategory(cat.id)),
              _progress(cat),
              Expanded(
                child: ScrollablePositionedList.builder(
                  itemScrollController: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
                  itemCount: cat.items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == cat.items.length) return _footer(cat, allDone);
                    return _DhikrCard(
                      item: cat.items[i],
                      done: Adhkar.i.doneOf(cat.id, i),
                      onTap: () => _tap(cat, i),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.item, required this.done, required this.onTap});

  final DhikrItem item;
  final int done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final finished = done >= item.count;
    return AnimatedOpacity(
      opacity: finished ? 0.55 : 1,
      duration: const Duration(milliseconds: 250),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        decoration: AppDecor.paper(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.text,
              textAlign: item.text.length > 140 ? TextAlign.justify : TextAlign.center,
              style: const TextStyle(color: AppColors.ink, fontSize: 21, height: 1.95),
            ),
            if (item.fadl.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.fadl,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkGold, fontSize: 14, height: 1.7),
              ),
            ],
            if (item.source.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'المصدر: ${item.source}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.inkGold.withValues(alpha: 0.8), fontSize: 12.5, height: 1.5),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: finished ? null : onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.tealRim,
                  foregroundColor: AppColors.textLight,
                  disabledBackgroundColor: AppColors.tealRim.withValues(alpha: 0.55),
                  disabledForegroundColor: AppColors.goldSoft,
                  shape: const StadiumBorder(),
                ),
                child: finished
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, size: 20),
                          SizedBox(width: 8),
                          Text('تمّ', style: TextStyle(fontSize: 17)),
                        ],
                      )
                    : Text(
                        item.count == 1
                            ? 'تمّت قراءته'
                            : '${arDigits(done)} / ${arDigits(item.count)}   اضغط للعدّ',
                        style: const TextStyle(fontSize: 17),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
