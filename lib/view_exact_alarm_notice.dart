// تنبيه المنبّهات الدقيقة: أندرويد 14 فما فوق يمنع هذا الإذن افتراضيًا، فيصل الأذان متأخرًا دقائق.
// يظهر شريط في الرئيسية ما دام الإذن ناقصًا، مع نافذة شرح تقود المستخدم إلى الإعداد (تُؤجَّل عند رفضها).
import 'package:flutter/material.dart';

import 'data_settings.dart';
import 'service_notifications.dart';
import 'theme_app.dart';

class ExactAlarmNotice extends StatefulWidget {
  const ExactAlarmNotice({super.key});

  @override
  State<ExactAlarmNotice> createState() => _ExactAlarmNoticeState();
}

class _ExactAlarmNoticeState extends State<ExactAlarmNotice> with WidgetsBindingObserver {
  bool _ok = true; // لا نُظهر شيئًا قبل أن نتحقق
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // عند العودة من إعدادات الهاتف نتحقق من جديد (فيختفي الشريط إن فُعِّل الإذن)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final ok = await NotificationService.i.canScheduleExact();
    if (!mounted) return;
    setState(() => _ok = ok);
    final snoozed = DateTime.now().millisecondsSinceEpoch < AppSettings.i.exactNagUntilMs;
    if (!ok && !snoozed) await _showSheet();
  }

  Future<void> _openSettings() async {
    // نؤجّل النافذة ساعة كي لا تظهر فور عودة المستخدم من الإعداد إن لم يفعّل شيئًا
    AppSettings.i.snoozeExactNag(const Duration(hours: 1));
    await NotificationService.i.openExactAlarmSettings();
  }

  Future<void> _showSheet() async {
    if (_sheetOpen || !mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return; // لا نزاحم شاشة أخرى مفتوحة
    _sheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMid,
      builder: (_) => _ExactAlarmSheet(onOpen: _openSettings),
    );
    _sheetOpen = false;
    // أُغلقت النافذة (سحبًا أو رجوعًا): لا نكرّرها قبل 12 ساعة على الأقل
    if (AppSettings.i.exactNagUntilMs <= DateTime.now().millisecondsSinceEpoch) {
      AppSettings.i.snoozeExactNag(const Duration(hours: 12));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ok) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: AppDecor.glass(borderColor: AppColors.gold),
        child: Row(
          children: [
            const Icon(Icons.alarm_off, color: AppColors.goldSoft),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الأذان قد يتأخر دقائق',
                      style: TextStyle(color: AppColors.textLight, fontSize: 16)),
                  SizedBox(height: 2),
                  Text('المنبّهات الدقيقة غير مفعّلة. فعّلها ليصلك الأذان في وقته.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _openSettings,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.bgDeep,
              ),
              child: const Text('تفعيل'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExactAlarmSheet extends StatelessWidget {
  const _ExactAlarmSheet({required this.onOpen});

  final Future<void> Function() onOpen;

  Widget _step(String n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(n, style: const TextStyle(color: AppColors.gold, fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppColors.textLight, fontSize: 15)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.alarm_off, color: AppColors.goldSoft),
                SizedBox(width: 10),
                Expanded(
                  child: Text('فعّل «المنبّهات والتذكيرات» كي لا يتأخر الأذان',
                      style: TextStyle(color: AppColors.gold, fontSize: 18)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'يمنع أندرويد 14 فما فوق هذا الإذن افتراضيًا. دونه قد يصل الأذان متأخرًا بضع دقائق، '
              'وتبقى بقية التطبيق تعمل عادةً.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 14),
            _step('١.', 'اضغط «فتح الإعداد الآن».'),
            _step('٢.', 'فعّل «السماح بضبط المنبّهات والتذكيرات» لتطبيق «رفيق الذاكرين».'),
            _step('٣.', 'ارجع إلى التطبيق، وسيختفي هذا التنبيه تلقائيًا.'),
            const Text(
              'قد تختلف التسمية قليلًا بحسب نوع هاتفك.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpen();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.bgDeep,
                ),
                child: const Text('فتح الإعداد الآن'),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  AppSettings.i.snoozeExactNag(const Duration(hours: 24));
                  Navigator.of(context).pop();
                },
                child: const Text('لاحقًا'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
