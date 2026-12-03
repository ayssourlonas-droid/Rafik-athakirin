// تنسيق الوقت بتوقيت مكان معيّن وبالأرقام التي اختارها المستخدم.
import 'data_repo.dart';
import 'data_settings.dart';
import 'service_timezone.dart';

const List<String> _monthsMashriq = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _monthsMaghrib = [
  'جانفي',
  'فيفري',
  'مارس',
  'أفريل',
  'ماي',
  'جوان',
  'جويلية',
  'أوت',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// اسم الشهر الميلادي (1–12) بحسب اختيار المستخدم: يناير… أو جانفي…
String gregMonthName(int month) =>
    (AppSettings.i.maghrebMonths ? _monthsMaghrib : _monthsMashriq)[month - 1];

String twoDigits(int n) => n < 10 ? '${arDigits(0)}${arDigits(n)}' : arDigits(n);

/// الساعة بنظام 12 ساعة بتوقيت [tzId] (فارغ = ساعة الهاتف).
String clockText(DateTime t, String tzId) {
  final w = TzService.wall(t, tzId);
  final h = w.hour % 12 == 0 ? 12 : w.hour % 12;
  final suffix = w.hour < 12 ? 'ص' : 'م';
  return '${arDigits(h)}:${twoDigits(w.minute)} $suffix';
}
