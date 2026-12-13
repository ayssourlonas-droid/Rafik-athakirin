// أوقات الصلاة: مواقيت اليوم، والصلاة القادمة بعدّاد تنازلي حيّ.
import 'dart:async';

import 'package:flutter/material.dart';

import 'data_format.dart';
import 'data_hijri.dart';
import 'data_prayerlog.dart';
import 'data_repo.dart';
import 'data_settings.dart';
import 'prayer_calc.dart';
import 'screen_settings.dart';
import 'service_timezone.dart';
import 'sheet_location.dart';
import 'theme_app.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    AppSettings.i.addListener(_refresh);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    AppSettings.i.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() => _now = DateTime.now());
  }

  static const List<String> _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  String _two(int n) => twoDigits(n);

  // الساعة تُعرض بتوقيت المكان المختار (لا بساعة الهاتف)
  String _clock(DateTime t) => clockText(t, AppSettings.i.tzId);

  String _countdown(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    return '${_two(h)}:${_two(m)}:${_two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.i;
    return AppScaffold(
      title: 'أوقات الصلاة',
      actions: [
        IconButton(
          tooltip: 'إعدادات الصلاة والأذان',
          iconSize: 36,
          padding: const EdgeInsets.all(6),
          icon: AppIcons.settings(size: 32),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(scope: SettingsScope.prayer)),
          ),
        ),
      ],
      body: s.hasLocation ? _content(s) : _noLocation(context),
    );
  }

  Widget _noLocation(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcons.location(size: 72),
            const SizedBox(height: 12),
            const Text(
              'حدّد موقعك لنحسب لك مواقيت الصلاة',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textLight, fontSize: 18),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => detectAndSaveLocation(context),
              icon: AppIcons.location(size: 26),
              label: const Text('تحديد موقعي تلقائيًا'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.bgDeep,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => pickPrimaryCityManually(context),
              icon: const Icon(Icons.location_city),
              label: const Text('تعذّر الـ GPS؟ اختر مدينتك'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.gold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(AppSettings s) {
    final place = s.nowAtPlace(); // تاريخ المكان المختار
    DayTimes day(int offset) =>
        s.timesFor(DateTime(place.year, place.month, place.day + offset, 12));
    final today = day(0);
    final tomorrow = day(1);

    // الصلاة القادمة (المفروضة فقط)
    Prayer? nextPrayer;
    DateTime? nextTime;
    for (final p in Prayer.values) {
      final t = today[p];
      if (p.isObligatory && t != null && t.isAfter(_now)) {
        nextPrayer = p;
        nextTime = t;
        break;
      }
    }
    if (nextPrayer == null && tomorrow[Prayer.fajr] != null) {
      nextPrayer = Prayer.fajr;
      nextTime = tomorrow[Prayer.fajr];
    }

    final weekday = _weekdays[place.weekday - 1];
    final hijri = Hijri.format(
        Hijri.fromGregorian(place.year, place.month, place.day, offsetDays: s.hijriOffset));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: AppDecor.glass(),
          child: Row(
            children: [
              AppIcons.location(size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.placeName.isEmpty ? 'موقعك' : s.placeName,
                  style: const TextStyle(color: AppColors.textLight, fontSize: 16),
                ),
              ),
              TextButton(
                onPressed: () => detectAndSaveLocation(context),
                child: const Text('تحديث'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            '$weekday • $hijri\n${arDigits(place.day)}/${arDigits(place.month)}/${arDigits(place.year)}   —   ${s.method.nameAr}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.6),
          ),
        ),
        if (nextPrayer != null && nextTime != null)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: AppDecor.glass(glow: true),
            child: Column(
              children: [
                Text('الصلاة القادمة: ${nextPrayer.nameAr}',
                    style: const TextStyle(color: AppColors.gold, fontSize: 20)),
                const SizedBox(height: 10),
                Text(
                  _countdown(nextTime.difference(_now)),
                  style: const TextStyle(
                    color: AppColors.goldSoft,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(_clock(nextTime),
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 15)),
              ],
            ),
          ),
        for (final p in Prayer.values)
          _row(
            p,
            today[p],
            isNext: p == nextPrayer && today[p] == nextTime,
            day: DateTime(place.year, place.month, place.day),
          ),
        _logCard(DateTime(place.year, place.month, place.day)),
        if (s.follows.isNotEmpty) ..._followSection(s),
        const SizedBox(height: 12),
        Text(
          'الحساب بطريقة «${s.method.nameAr}». غيّر الطريقة أو اضبط الدقائق من الإعدادات لتطابق جدول بلدك أو مسجدك.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      ],
    );
  }

  /// مدن الأقارب: الصلاة القادمة في كل مدينة بتوقيتها.
  List<Widget> _followSection(AppSettings s) {
    return [
      const SizedBox(height: 14),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text('مدن الأقارب', style: TextStyle(color: AppColors.gold, fontSize: 16)),
      ),
      for (final f in s.follows) _followRow(s, f),
    ];
  }

  Widget _followRow(AppSettings s, FollowCity f) {
    final fnow = TzService.nowAt(f.tz);
    Prayer? np;
    DateTime? nt;
    for (var d = 0; d <= 1 && np == null; d++) {
      final times = s.followTimes(f, DateTime(fnow.year, fnow.month, fnow.day + d, 12));
      for (final p in Prayer.values) {
        final t = times[p];
        if (p.isObligatory && t != null && t.isAfter(_now)) {
          np = p;
          nt = t;
          break;
        }
      }
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppDecor.glass(),
      child: Row(
        children: [
          Expanded(
            child: Text(f.name, style: const TextStyle(color: AppColors.textLight, fontSize: 17)),
          ),
          Text(
            np == null || nt == null ? '--' : '${np.nameAr} ${clockText(nt, f.tz)}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
        ],
      ),
    );
  }

  static const List<String> _weekdayShort = [
    'اثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
    'أحد',
  ];

  /// ملخص الصلوات المؤدّاة اليوم وآخر سبعة أيام (يعلّمها المستخدم بنفسه).
  Widget _logCard(DateTime today) {
    final log = PrayerLog.i;
    final done = log.countOn(today);
    final days = [for (var i = 6; i >= 0; i--) DateTime(today.year, today.month, today.day - i)];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppDecor.glass(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المؤدّاة اليوم: ${arDigits(done)} من ${arDigits(5)}',
            style: const TextStyle(color: AppColors.textLight, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'علّم كل صلاة بالدائرة بعد أدائها؛ السجل على جهازك وحدك.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 14,
                            height: 4 + 40 * log.countOn(d) / 5,
                            decoration: BoxDecoration(
                              color: d == today ? AppColors.gold : AppColors.goldSoft,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _weekdayShort[d.weekday - 1],
                        style: TextStyle(
                          color: d == today ? AppColors.gold : AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                      Text(
                        arDigits(log.countOn(d)),
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(Prayer p, DateTime? t, {required bool isNext, required DateTime day}) {
    final log = PrayerLog.i;
    final done = log.done(day, p);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: AppDecor.glass(
        glow: isNext,
        radius: 22,
        borderColor: isNext ? AppColors.gold : AppColors.cardBorder,
        borderWidth: isNext ? 1.6 : 1,
      ),
      child: Row(
        children: [
          Text(p.nameAr,
              style: TextStyle(
                color: p == Prayer.sunrise ? AppColors.textMuted : AppColors.textLight,
                fontSize: 19,
              )),
          const Spacer(),
          Text(t == null ? '--' : _clock(t),
              style: TextStyle(
                color: isNext ? AppColors.goldSoft : AppColors.textLight,
                fontSize: 19,
                fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
              )),
          if (p.isObligatory)
            GestureDetector(
              onTap: () {
                log.toggle(day, p);
                setState(() {});
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: Icon(
                  done ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: done ? const Color(0xFF4CAF50) : AppColors.textMuted,
                  size: 30,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
