// الإعدادات بحسب القسم (أيقونة الإعدادات في كل قسم تفتح إعداداته وحدها):
//  • عامة (الرئيسية): شكل الأرقام وأسماء الأشهر والتقويم الهجري.
//  • الصلاة (شاشة المواقيت): الموقع، طريقة الحساب، صوت الأذان ووضعه لكل صلاة، الصلاحيات.
//  • القرآن: الورد اليومي وتذكيره.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data_format.dart';
import 'data_hijri.dart';
import 'data_repo.dart';
import 'data_settings.dart';
import 'data_wird.dart';
import 'prayer_calc.dart';
import 'data_fonts.dart';
import 'screen_about.dart';
import 'screen_fonts.dart';
import 'service_lockscreen.dart';
import 'service_notifications.dart';
import 'sheet_location.dart';
import 'theme_app.dart';

/// أي إعدادات تُعرض: كل قسم يفتح إعداداته وحدها.
enum SettingsScope { general, prayer, quran }

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.scope = SettingsScope.prayer});

  final SettingsScope scope;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  // المعاينة تُشغَّل من ملفات res/raw نفسها التي يستعملها الإشعار (نسخة واحدة من الصوت)
  static const MethodChannel _preview = MethodChannel('rafiq/adhan_preview');
  String? _playing; // اسم المورد الجاري تشغيله (adhan_a1_full ...)
  bool _notifOk = false;
  bool _exactOk = false;
  bool _fsiOk = true;

  @override
  void initState() {
    super.initState();
    AppSettings.i.addListener(_onChanged);
    Wird.i.addListener(_onChanged);
    WidgetsBinding.instance.addObserver(this);
    _preview.setMethodCallHandler((call) async {
      if (call.method == 'completed' && mounted) setState(() => _playing = null);
    });
    _loadPermissions();
  }

  @override
  void dispose() {
    AppSettings.i.removeListener(_onChanged);
    Wird.i.removeListener(_onChanged);
    WidgetsBinding.instance.removeObserver(this);
    _preview.setMethodCallHandler(null);
    _preview.invokeMethod<void>('stop').catchError((_) {});
    super.dispose();
  }

  // عند العودة من إعدادات الهاتف نحدّث حالة الصلاحيات
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadPermissions();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPermissions() async {
    final n = await NotificationService.i.notificationsEnabled();
    final e = await NotificationService.i.canScheduleExact();
    final f = await LockScreenService.fsiAllowed();
    if (mounted) {
      setState(() {
        _notifOk = n;
        _exactOk = e;
        _fsiOk = f;
      });
    }
  }

  Future<void> _togglePreview(String voice, AdhanMode mode) async {
    final file = 'adhan_${voice}_${mode.name}';
    try {
      if (_playing == file) {
        await _preview.invokeMethod<void>('stop');
        if (mounted) setState(() => _playing = null);
        return;
      }
      await _preview.invokeMethod<void>('play', {'name': file});
      if (mounted) setState(() => _playing = file);
    } on PlatformException {
      if (mounted) {
        setState(() => _playing = null);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذّر تشغيل المعاينة')));
      }
    }
  }

  String _signed(int v) {
    if (v == 0) return arDigits(0);
    return v > 0 ? '+${arDigits(v)}' : '-${arDigits(-v)}';
  }

  Widget _digitChip(String label, bool latin) {
    final selected = AppSettings.i.latinDigits == latin;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: Colors.transparent,
      selectedColor: AppColors.gold,
      labelStyle: TextStyle(color: selected ? AppColors.bgDeep : AppColors.textLight),
      side: const BorderSide(color: AppColors.cardBorder),
      onSelected: (_) => AppSettings.i.setLatinDigits(latin),
    );
  }

  Widget _monthChip(String label, bool maghreb) {
    final selected = AppSettings.i.maghrebMonths == maghreb;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: Colors.transparent,
      selectedColor: AppColors.gold,
      labelStyle: TextStyle(color: selected ? AppColors.bgDeep : AppColors.textLight),
      side: const BorderSide(color: AppColors.cardBorder),
      onSelected: (_) => AppSettings.i.setMaghrebMonths(maghreb),
    );
  }

  Widget _section(String title, List<Widget> children) {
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

  Widget _voiceTile(AdhanVoice v) {
    final s = AppSettings.i;
    final selected = s.voiceId == v.id;
    Widget preview(AdhanMode m, String label) {
      final file = 'adhan_${v.id}_${m.name}';
      final on = _playing == file;
      return TextButton.icon(
        onPressed: () => _togglePreview(v.id, m),
        icon: Icon(on ? Icons.stop_circle_outlined : Icons.play_circle_outline, size: 20),
        label: Text(on ? 'إيقاف' : label),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: AppDecor.glass(
        radius: 20,
        borderColor: selected ? AppColors.gold : AppColors.cardBorder,
        borderWidth: selected ? 1.6 : 1,
      ),
      child: Column(
        children: [
          ListTile(
            dense: true,
            onTap: () => s.setVoice(v.id),
            leading: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: AppColors.gold,
            ),
            title: Text(v.nameAr, style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              preview(AdhanMode.short, 'معاينة المختصر'),
              preview(AdhanMode.full, 'معاينة الكامل'),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.i;
    return AppScaffold(
      title: switch (widget.scope) {
        SettingsScope.general => 'الإعدادات العامة',
        SettingsScope.prayer => 'إعدادات الصلاة والأذان',
        SettingsScope.quran => 'إعدادات القرآن',
      },
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.scope == SettingsScope.prayer) ...[
          _section('موقعك (تلقائي بالـ GPS)', [
            Text(
              s.hasLocation ? (s.placeName.isEmpty ? 'موقع محفوظ' : s.placeName) : 'لم يُحدَّد بعد',
              style: const TextStyle(color: AppColors.textLight, fontSize: 16),
            ),
            if (s.manualPrimary)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'الموقع محدد يدويًا الآن؛ اضغط الزر ليعود التحديد تلقائيًا.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => detectAndSaveLocation(context),
              icon: AppIcons.location(size: 24),
              label: const Text('تحديث موقعي (GPS)'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.bgDeep,
              ),
            ),
          ]),
          _section('مدن الأقارب', [
            Text(
              'أضف مدنًا يقيم فيها أقاربك. بعد أذان كل مدينة بـ${arDigits(NotificationService.followDelayMin)} دقائق يصلك إشعار صامت دون صوت أذان.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            for (var i = 0; i < s.follows.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.follows[i].name,
                    style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
                trailing: IconButton(
                  tooltip: 'حذف',
                  icon: const Icon(Icons.delete_outline, color: AppColors.gold),
                  onPressed: () => s.removeFollow(i),
                ),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: s.follows.length >= AppSettings.maxFollows
                  ? null
                  : () => showCityPicker(
                        context,
                        title: 'أضف مدينة قريبك',
                        onPick: s.addFollow,
                      ),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: Text(s.follows.length >= AppSettings.maxFollows
                  ? 'بلغت الحد الأقصى (${arDigits(AppSettings.maxFollows)} مدن)'
                  : 'إضافة مدينة'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.gold),
            ),
          ]),
          _section('طريقة الحساب', [
            DropdownButton<String>(
              isExpanded: true,
              value: s.methodId,
              dropdownColor: AppColors.bgMid,
              style: const TextStyle(color: AppColors.textLight, fontSize: 16),
              items: [
                for (final m in kMethods) DropdownMenuItem<String>(value: m.id, child: Text(m.nameAr)),
              ],
              onChanged: (v) {
                if (v != null) s.setMethod(v);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('العصر بالمذهب الحنفي (ظل مثلين)',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15)),
              value: s.hanafi,
              onChanged: s.setHanafi,
            ),
            const Text(
              'اختر الطريقة المعتمدة في بلدك. وإن اختلف الوقت دقيقة أو دقيقتين عن جدول مسجدك فاضبطه من «ضبط الدقائق».',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ]),
          _section('ضبط الدقائق', [
            for (final p in Prayer.values.where((p) => p.isObligatory))
              Row(
                children: [
                  Text(p.nameAr, style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => s.setAdjust(p, s.adjustOf(p) - 1),
                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.gold),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      _signed(s.adjustOf(p)),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textLight, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    onPressed: () => s.setAdjust(p, s.adjustOf(p) + 1),
                    icon: const Icon(Icons.add_circle_outline, color: AppColors.gold),
                  ),
                ],
              ),
            const Text(
              'دقائق تُضاف إلى وقت الصلاة (أو تُطرح) في العرض والأذان معًا.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ]),
          ],
          if (widget.scope == SettingsScope.general) ...[
          _section('شكل الأرقام', [
            Wrap(
              spacing: 8,
              children: [
                _digitChip('عربية ٠١٢٣٤٥٦٧٨٩', false),
                _digitChip('لاتينية 0123456789', true),
              ],
            ),
          ]),
          _section('أسماء الأشهر الميلادية', [
            Wrap(
              spacing: 8,
              children: [
                _monthChip('يناير · فبراير · أبريل', false),
                _monthChip('جانفي · فيفري · أفريل', true),
              ],
            ),
          ]),
          _section('التقويم الهجري', [
            Builder(builder: (context) {
              final now = s.nowAtPlace();
              final h = Hijri.fromGregorian(now.year, now.month, now.day, offsetDays: s.hijriOffset);
              return Row(
                children: [
                  Expanded(
                    child: Text(Hijri.format(h),
                        style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
                  ),
                  IconButton(
                    onPressed: () => s.setHijriOffset(s.hijriOffset - 1),
                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.gold),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      s.hijriOffset == 0
                          ? arDigits(0)
                          : (s.hijriOffset > 0
                              ? '+${arDigits(s.hijriOffset)}'
                              : '-${arDigits(-s.hijriOffset)}'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textLight, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    onPressed: () => s.setHijriOffset(s.hijriOffset + 1),
                    icon: const Icon(Icons.add_circle_outline, color: AppColors.gold),
                  ),
                ],
              );
            }),
            const Text(
              'الحساب جدولي تقريبي وقد يختلف يومًا عن الرؤية أو عن أم القرى؛ اضبط الأيام ليوافق بلدك.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ]),
          _section('خط التطبيق', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.text_fields, color: AppColors.gold),
              title: const Text('اختيار خط الواجهة',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15)),
              subtitle: Text(UiFonts.byId(s.uiFont).label,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              trailing: const Icon(Icons.chevron_left, color: AppColors.textMuted),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const FontPickerScreen())),
            ),
          ]),
          _section('عن التطبيق', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline, color: AppColors.gold),
              title: const Text('المصادر والتراخيص وسياسة الخصوصية',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15)),
              trailing: const Icon(Icons.chevron_left, color: AppColors.textMuted),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
          ]),
          ],
          if (widget.scope == SettingsScope.prayer) ...[
          _section('صوت الأذان', [
            for (final v in kAdhanVoices) _voiceTile(v),
          ]),
          _section('وضع الأذان لكل صلاة', [
            for (final p in Prayer.values.where((p) => p.isObligatory))
              Row(
                children: [
                  Text(p.nameAr, style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
                  const Spacer(),
                  DropdownButton<AdhanMode>(
                    value: s.modeOf(p),
                    dropdownColor: AppColors.bgMid,
                    style: const TextStyle(color: AppColors.textLight, fontSize: 15),
                    items: [
                      for (final m in AdhanMode.values)
                        DropdownMenuItem<AdhanMode>(value: m, child: Text(m.nameAr)),
                    ],
                    onChanged: (m) {
                      if (m != null) s.setMode(p, m);
                    },
                  ),
                ],
              ),
          ]),
          _section('شاشة الأذان فوق القفل', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('إظهار شاشة الأذان',
                  style: TextStyle(color: AppColors.textLight)),
              subtitle: const Text(
                'تظهر عند حلول الوقت إذا كان الهاتف مقفلًا أو شاشته مطفأة، وفيها زر لإيقاف الأذان. '
                'إن كان الهاتف مفتوحًا يظهر إشعار عادي.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              value: s.adhanLockScreen,
              onChanged: s.setAdhanLockScreen,
            ),
            _status('إذن الإشعارات بملء الشاشة', _fsiOk),
            if (!_fsiOk)
              const Padding(
                padding: EdgeInsets.only(top: 2, bottom: 6),
                child: Text(
                  'بدون هذا الإذن يظهر إشعار منبثق لمدة ٦٠ ثانية بدل الشاشة. فعّله من «الوصول الخاص» في إعدادات الهاتف.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    await LockScreenService.openFsiSettings();
                  },
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.gold),
                  child: const Text('فتح إعداد الإذن'),
                ),
                TextButton(
                  onPressed: _loadPermissions,
                  child: const Text('تحقق من الحالة'),
                ),
              ],
            ),
          ]),
          _section('الشريط الهادئ', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('إشعار صغير بالوقت المتبقي للصلاة القادمة',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15)),
              value: s.countdownEnabled,
              onChanged: s.setCountdown,
            ),
          ]),
          _section('الصلاحيات والتجربة', [
            _status('الإشعارات', _notifOk),
            _status('المنبّهات الدقيقة (لتوقيت الأذان بالثانية)', _exactOk),
            if (!_exactOk)
              const Padding(
                padding: EdgeInsets.only(top: 2, bottom: 6),
                child: Text(
                  'بدونها قد يتأخر الأذان دقائق. اضغط «السماح…» ثم فعّل «المنبّهات والتذكيرات» لهذا التطبيق.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () async {
                    await NotificationService.i.requestPermissions();
                    await _loadPermissions();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.bgDeep,
                  ),
                  child: const Text('السماح بالإشعارات والمنبّهات'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await NotificationService.i.requestPermissions();
                    final mode = s.modeOf(Prayer.dhuhr);
                    final msg = await NotificationService.i.scheduleTest(s, mode);
                    messenger.showSnackBar(SnackBar(content: Text(msg)));
                  },
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.gold),
                  child: const Text('جرّب الأذان بعد ١٠ ثوانٍ'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              NotificationService.i.lastReport?.summary ?? 'لم تُجدوَل الإشعارات بعد',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            const Text(
              'بعض الهواتف (شاومي، هواوي، أوبو...) توقف التطبيقات في الخلفية. إن لم يصلك الأذان، '
              'عطّل توفير البطارية لهذا التطبيق وفعّل التشغيل التلقائي من إعدادات الهاتف.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Text(
              'أسماء المدن مضمّنة في التطبيق (تعمل دون إنترنت ولا يُرسَل موقعك إلى أي جهة). '
              'المصدر: GeoNames — geonames.org (ترخيص CC BY 4.0).',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.6),
            ),
          ),
          ],
          if (widget.scope == SettingsScope.quran) ..._quranSections(),
        ],
      ),
    );
  }

  String _fmtTime(int minutes) {
    final h24 = minutes ~/ 60;
    final m = minutes % 60;
    final h = h24 % 12 == 0 ? 12 : h24 % 12;
    return '${arDigits(h)}:${twoDigits(m)} ${h24 < 12 ? 'ص' : 'م'}';
  }

  Future<void> _setRiwaya(bool warsh) async {
    final ok = await AppSettings.i.setWarsh(warsh);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر تحميل الرواية، بقيت الرواية السابقة')),
      );
    }
  }

  /// إعدادات القرآن وحده: الرواية، وعدد صفحات الورد اليومي وتذكيره.
  List<Widget> _quranSections() {
    final w = Wird.i;
    final s = AppSettings.i;
    return [
      _section('رواية القرآن', [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('حفص عن عاصم')),
            ButtonSegment<bool>(value: true, label: Text('ورش عن نافع')),
          ],
          selected: {s.warsh},
          onSelectionChanged: (v) => _setRiwaya(v.first),
          style: SegmentedButton.styleFrom(
            foregroundColor: AppColors.textLight,
            selectedForegroundColor: AppColors.bgDeep,
            selectedBackgroundColor: AppColors.gold,
            side: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.warsh
              ? 'ورش عن نافع: الرواية المتداولة في تونس والجزائر والمغرب وليبيا. النص والخط من مجمع الملك فهد.'
              : 'حفص عن عاصم: رواية مصحف المدينة، وهي الأوسع انتشارًا في العالم الإسلامي (الافتراضي).',
          style: const TextStyle(color: AppColors.textLight, fontSize: 13.5, height: 1.7),
        ),
        const SizedBox(height: 8),
        const Text(
          'القراءات كلها متواترة والفروق بينها في النطق وبعض الكلمات ولا تناقض في المعنى. في ورش يبقى ترقيم '
          'الآيات وتقسيم صفحات المصحف والتفسير الميسّر على ترقيم حفص ليتسق كل شيء، فقد تختلف أرقام بعض '
          'الآيات عمّا في مصحف ورش المطبوع، ولا يختلف النص المقروء.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.7),
        ),
      ]),
      _section('الورد اليومي', [
        Row(
          children: [
            const Text('عدد الصفحات يوميًا',
                style: TextStyle(color: AppColors.textLight, fontSize: 16)),
            const Spacer(),
            IconButton(
              onPressed: () => w.setGoal(w.goal - 1),
              icon: const Icon(Icons.remove_circle_outline, color: AppColors.gold),
            ),
            SizedBox(
              width: 64,
              child: Text('${arDigits(w.goal)} ص',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
            ),
            IconButton(
              onPressed: () => w.setGoal(w.goal + 1),
              icon: const Icon(Icons.add_circle_outline, color: AppColors.gold),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final n in const [1, 2, 5, 10, 20])
              ChoiceChip(
                label: Text(n == 20 ? 'جزء (${arDigits(n)})' : arDigits(n)),
                selected: w.goal == n,
                showCheckmark: false,
                backgroundColor: Colors.transparent,
                selectedColor: AppColors.gold,
                labelStyle: TextStyle(color: w.goal == n ? AppColors.bgDeep : AppColors.textLight),
                side: const BorderSide(color: AppColors.cardBorder),
                onSelected: (_) => w.setGoal(n),
              ),
          ],
        ),
      ]),
      _section('تذكير الورد', [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.gold,
          title: const Text('تذكير يومي بالورد', style: TextStyle(color: AppColors.textLight)),
          subtitle: Text(
            'الساعة ${_fmtTime(s.wirdReminderMinutes)} — يحتاج إذن الإشعارات وتحديد موقعك',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          value: s.wirdReminder,
          onChanged: s.setWirdReminder,
        ),
        if (s.wirdReminder)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                      hour: s.wirdReminderMinutes ~/ 60, minute: s.wirdReminderMinutes % 60),
                );
                if (t != null) s.setWirdReminderTime(t.hour * 60 + t.minute);
              },
              icon: const Icon(Icons.schedule, size: 18),
              label: const Text('تغيير الوقت'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gold,
                side: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
      ]),
    ];
  }

  Widget _status(String label, bool ok) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.error_outline,
              color: ok ? AppColors.quoteGreen : AppColors.bookmarkRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
