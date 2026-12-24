// خطوط الواجهة التي يختار المستخدم منها (كلها بترخيص SIL OFL 1.1، وتُستعمل دون تعديل).
// خط المصحف (UthmanicHafs أو UthmanicWarsh بحسب الرواية، AppText.quranFont) مستقل عنها ولا يتأثر بها.
class UiFont {
  const UiFont(this.id, this.label, this.family);

  final String id; // المحفوظ في الإعدادات
  final String label; // الاسم المعروض
  final String? family; // اسم العائلة في pubspec.yaml؛ null = خط النظام
}

class UiFonts {
  static const List<UiFont> all = [
    UiFont('', 'خط النظام (الافتراضي)', null),
    UiFont('amiri', 'الأميري', 'Amiri'),
    UiFont('scheherazade', 'شهرزاد الجديد', 'ScheherazadeNew'),
    UiFont('tajawal', 'تجوال', 'Tajawal'),
    UiFont('almarai', 'المراعي', 'Almarai'),
    UiFont('aref_ruqaa', 'عارف رقعة (زخرفي)', 'ArefRuqaa'),
  ];

  static UiFont byId(String id) => all.firstWhere((f) => f.id == id, orElse: () => all.first);
}
