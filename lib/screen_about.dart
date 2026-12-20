// عن التطبيق: المصادر والتراخيص وسياسة الخصوصية (تُفتح من الإعدادات العامة).
import 'package:flutter/material.dart';

import 'theme_app.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const List<(String, String)> _sources = [
    (
      'نص القرآن الكريم وخط المصحف',
      'مجمع الملك فهد لطباعة المصحف الشريف: النص والخط «KFGQPC Uthmanic Script HAFS» الإصدار 2.2. '
          'يُستعمل كما هو دون تعديل، وحقوقه محفوظة للمجمع.',
    ),
    (
      'حدود صفحات المصحف',
      'بيانات مجمع الملك فهد (604 صفحة) عبر مشروع QUL.',
    ),
    (
      'التفسير الميسر',
      'مجمع الملك فهد لطباعة المصحف الشريف.',
    ),
    (
      'الأحاديث',
      'الأربعون النووية وتتمتها: الإمام النووي، تخريج وشرح غريبها أحمد عبد الرزاق البكري، '
          'دار السلام. من نسخة IslamHouse.com.',
    ),
    (
      'الأسماء الحسنى',
      'مؤسسة الدرر السنية (dorar.net): إحصاء وشرح الشيخ علوي بن عبدالقادر السقاف.',
    ),
    (
      'الأذكار',
      'حصن المسلم. القوائم من مشروع osamayy/azkar-db، ولم يُعتمد نص إلا بعد مطابقته لمصدرين مفتوحين آخرين '
          '(rn0x/Adhkar-json وSeen-Arabic).',
    ),
    (
      'السيرة النبوية',
      'سيرة ابن هشام، طبعة مصطفى السقا وإبراهيم الأبياري وعبد الحفيظ شلبي، '
          'من مدونة OpenITI (نسخة Shamela0023833) بترخيص CC BY-NC-SA 4.0 (creativecommons.org/licenses/by-nc-sa/4.0). '
          'عُدِّل النص بإزالة علامات الصفحات والحواشي وتقسيمه إلى أبواب وفقرات وأبيات، '
          'ويُتاح النص المعدَّل بالترخيص نفسه للاستعمال غير التجاري.',
    ),
    (
      'خطوط الواجهة',
      'الأميري (The Amiri Project Authors)، شهرزاد الجديد (SIL Global)، تجوال (Boutros International)، '
          'المراعي (The Almarai Project Authors)، عارف رقعة (The Aref Ruqaa Project Authors). '
          'كلها بترخيص SIL Open Font License 1.1، وتُستعمل دون تعديل.',
    ),
    (
      'شخصيات دليل الوضوء والصلاة',
      'حزمة Universal Base Characters من Quaternius (quaternius.com) بترخيص CC0. عُدِّلت: تخفيف المثلثات، '
          'وإزالة ملامح الوجه، وإضافة ملابس الوضوء والصلاة.',
    ),
    (
      'أسماء المدن',
      'GeoNames — geonames.org (ترخيص CC BY 4.0).',
    ),
  ];

  static const List<String> _privacy = [
    'لا يتصل التطبيق بالإنترنت ولا يطلب إذنه، ولا يجمع بياناتك ولا يشاركها مع أي جهة. لا حسابات ولا إعلانات ولا أدوات تحليل.',
    'الموقع: يُستعمل على جهازك وحده لحساب مواقيت الصلاة واتجاه القبلة وتسمية أقرب مدينة، ولا يُرسَل إلى أي خادم.',
    'ما يُحفظ على جهازك فقط: إعداداتك، موقعك المختار، العلامات المرجعية، عدّاد المسبحة، الورد، وسجل الصلوات. '
        'يُحذف كله بحذف التطبيق أو بمسح بياناته من إعدادات الهاتف.',
    'الإذونات: الإشعارات لإيصال الأذان والتذكيرات، والمنبّهات الدقيقة لإيقاظ الأذان في وقته، '
        'والموقع لما سبق، والتشغيل عند إعادة تشغيل الهاتف لإعادة ضبط الأذان، وخدمة أمامية للعدّ بأزرار الصوت إن فعّلتها.',
    'يجدّد التطبيق جدول الأذان تلقائيًا بمهمة خلفية على جهازك كل يوم دون اتصال بأي خادم.',
    'يمكنك سحب أي إذن في أي وقت من إعدادات الهاتف، وتبقى بقية ميزات التطبيق تعمل.',
  ];

  static Widget _card(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: AppDecor.glass(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.gold, fontSize: 17)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  static Widget _para(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.textLight, fontSize: 14, height: 1.7),
      ),
    );
  }

  static Widget _source(String name, String detail) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(color: AppColors.goldSoft, fontSize: 14)),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.6),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'عن التطبيق',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _card('رفيق الذاكرين', [
            _para('تطبيق إسلامي يضم القرآن الكريم والتفسير والمصحف، ومواقيت الصلاة والأذان والقبلة، '
                'والأذكار والمسبحة والأحاديث والسيرة والأسماء الحسنى. يعمل كله دون إنترنت.'),
          ]),
          _card('المصادر والتراخيص', [
            for (final s in _sources) _source(s.$1, s.$2),
          ]),
          _card('سياسة الخصوصية', [
            for (final t in _privacy) _para(t),
          ]),
        ],
      ),
    );
  }
}
