// تجديد جدول الأذان تلقائيًا في الخلفية (WorkManager) دون فتح التطبيق.
// مهمة دورية كل 24 ساعة؛ تجدّد الأذان فقط متى بقي له 10 أيام أو أقل (انظر renewAdhanInBackground).
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:workmanager/workmanager.dart';

import 'data_settings.dart';
import 'service_notifications.dart';

@pragma('vm:entry-point')
void renewalDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await AppSettings.i.init();
      await NotificationService.i.renewAdhanInBackground(AppSettings.i);
    } catch (_) {}
    return true;
  });
}

class AdhanRenewal {
  static Future<void> register() async {
    try {
      await Workmanager().initialize(renewalDispatcher);
      await Workmanager().registerPeriodicTask(
        'adhan-renewal',
        'adhanRenewal',
        frequency: const Duration(hours: 24),
      );
    } catch (_) {}
  }
}
