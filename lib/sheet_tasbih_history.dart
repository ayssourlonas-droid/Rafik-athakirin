// سجل التسبيح: ملخص آخر ٧ أيام، ثم الأيام السابقة بتفصيلها حسب الذكر (محفوظ على الجهاز).
import 'package:flutter/material.dart';

import 'data_format.dart';
import 'data_repo.dart';
import 'data_tasbih.dart';
import 'theme_app.dart';

void showTasbihHistory(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bgMid,
    builder: (_) => const _HistorySheet(),
  );
}

const List<String> _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String _dayLabel(int index, DateTime d) {
  if (index == 0) return 'اليوم';
  if (index == 1) return 'أمس';
  return '${_weekdays[d.weekday - 1]} ${arDigits(d.day)} ${gregMonthName(d.month)}';
}

class _HistorySheet extends StatelessWidget {
  const _HistorySheet();

  @override
  Widget build(BuildContext context) {
    final days = Tasbih.i.history(days: 60);
    // الأيام المعروضة: اليوم دائمًا، وما قبله إن كان فيه تسبيح
    final shown = <MapEntry<int, TasbihDay>>[
      for (var i = 0; i < days.length; i++)
        if (i == 0 || days[i].total > 0) MapEntry(i, days[i]),
    ];
    final week = days.take(7).fold<int>(0, (a, d) => a + d.total);
    final best = days.fold<int>(0, (a, d) => d.total > a ? d.total : a);
    final maxTotal = best == 0 ? 1 : best;
    final hasPast = days.skip(1).any((d) => d.total > 0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('سجل التسبيح', style: TextStyle(color: AppColors.gold, fontSize: 18)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _stat('آخر ${arDigits(7)} أيام', week == 0 ? '—' : arDigits(week))),
                const SizedBox(width: 8),
                Expanded(
                    child: _stat('المتوسط اليومي', week == 0 ? '—' : arDigits((week / 7).round()))),
                const SizedBox(width: 8),
                Expanded(child: _stat('أفضل يوم', best == 0 ? '—' : arDigits(best))),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in shown) _row(context, e.key, e.value, maxTotal),
                  if (!hasPast)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'لا أيام سابقة بعد. يُسجَّل كل يوم تلقائيًا ويظهر هنا من الغد.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'السجل محفوظ على هذا الجهاز فقط (آخر ${arDigits(120)} يومًا).',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: AppDecor.glass(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.textLight, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int index, TasbihDay day, int maxTotal) {
    final entries = day.byDhikr.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final frac = (day.total / maxTotal).clamp(0.0, 1.0).toDouble();
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        iconColor: AppColors.gold,
        collapsedIconColor: AppColors.textMuted,
        title: Row(
          children: [
            Expanded(
              child: Text(_dayLabel(index, day.date),
                  style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
            ),
            Text(day.total == 0 ? 'لم تسبّح بعد' : arDigits(day.total),
                style: TextStyle(
                    color: day.total == 0 ? AppColors.textMuted : AppColors.gold,
                    fontSize: day.total == 0 ? 13 : 17,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 5,
              backgroundColor: AppColors.cardBorder,
              color: AppColors.gold,
            ),
          ),
        ),
        children: [
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('لا تفاصيل لهذا اليوم.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(Tasbih.i.nameOf(e.key),
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
                  ),
                  Text(arDigits(e.value),
                      style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
