// «كتاب القرآن»: يفتح مباشرة على آخر نوع عرض استخدمتَه (بطاقات / صفحة / مصحف)، وعلى آخر صفحة
// قرأتَ فيها من المصحف، بصفحة تملأ الشاشة.
// لمسة على الصفحة تُظهر الأشرطة أو تُخفيها: في الأعلى الرجوع والورد والإعدادات (إعدادات القرآن وحده) والأنواع والفهرس،
// وأيقونة الأنواع تفتح شريطًا بالأنواع الثلاثة، وفي أسفل المصحف رقم الصفحة والأسهم.
import 'package:flutter/material.dart';

import 'data_bookmarks.dart';
import 'data_repo.dart';
import 'data_wird.dart';
import 'screen_quran_list.dart';
import 'screen_settings.dart';
import 'screen_wird.dart';
import 'theme_app.dart';
import 'view_mushaf_pages.dart';
import 'view_quran_cards.dart';
import 'view_quran_flow.dart';

class QuranBookScreen extends StatefulWidget {
  const QuranBookScreen({super.key});

  @override
  State<QuranBookScreen> createState() => _QuranBookScreenState();
}

class _QuranBookScreenState extends State<QuranBookScreen> {
  static const List<String> _modeLabels = ['بطاقات', 'صفحة', 'المصحف'];

  final Future<void> _pages = Repo.i.loadPages();
  late int _start;
  late int _current;
  late int _mode; // 0 بطاقات، 1 صفحة، 2 مصحف
  int _epoch = 0; // يتغيّر عند القفز من الفهرس ليُبنى العرض على الصفحة الجديدة
  bool _chrome = false; // ظهور الأشرطة
  bool _typesOpen = false; // شريط الأنواع الثلاثة مفتوح

  @override
  void initState() {
    super.initState();
    final last = Bookmarks.i.lastPage;
    _start = (last >= 1 && last <= Repo.pageCount) ? last : 1;
    _current = _start;
    _mode = Bookmarks.i.lastMode;
  }

  void _onPage(int p) {
    _current = p; // دون setState: يُستدعى أثناء البناء
    Bookmarks.i.setLastPage(p);
    Wird.i.visit(p); // تُحتسب في الورد إن بقيتَ عليها بضع ثوانٍ
  }

  @override
  void dispose() {
    Wird.i.leave();
    super.dispose();
  }

  void _toggleChrome() {
    setState(() {
      _chrome = !_chrome;
      if (!_chrome) _typesOpen = false;
    });
  }

  void _hideChrome() {
    if (!_chrome && !_typesOpen) return;
    setState(() {
      _chrome = false;
      _typesOpen = false;
    });
  }

  void _setMode(int m) {
    if (m != 2) Wird.i.leave(); // ترك المصحف: لا تُحتسب صفحة لم تُقرأ في الورد
    Bookmarks.i.setLastMode(m);
    setState(() {
      _mode = m;
      _start = _current; // العودة إلى المصحف تفتح على آخر صفحة وصلتَ إليها
      _typesOpen = false;
      _chrome = false;
    });
  }

  void _push(Widget screen) {
    _hideChrome();
    final before = AppText.warsh;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) {
      // تغيّرت الرواية من الإعدادات: نعيد بناء العرض بنصها ونبقى على الصفحة نفسها
      if (mounted && AppText.warsh != before) {
        setState(() {
          _start = _current;
          _epoch++;
        });
      }
    });
  }

  Future<void> _openIndex() async {
    final page = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => const QuranListScreen(pickPage: true)),
    );
    if (page == null || !mounted) return;
    setState(() {
      _start = page;
      _current = page;
      _epoch++;
      _chrome = false;
      _typesOpen = false;
    });
  }

  /// أول كتلة فيها آيات في الصفحة الحالية: منها نبدأ عرض البطاقات والصفحة المتصلة.
  MushafBlock? _anchor() {
    for (final blk in Repo.i.pageBlocks(_current)) {
      if (blk.ayahs.isNotEmpty) return blk;
    }
    return null;
  }

  Widget _content() {
    if (_mode == 2) {
      return MushafPagesView(
        key: ValueKey('book$_epoch'),
        initialPage: _start,
        onPageChanged: _onPage,
        immersive: true,
        chromeVisible: _chrome,
        onToggleChrome: _toggleChrome,
        onHideChrome: _hideChrome,
      );
    }
    final b = _anchor();
    final s = Repo.i.surah(b?.surah ?? 1);
    final ayah = b?.ayahs.first;
    final Widget view = _mode == 0
        ? AyahCardsView(key: ValueKey('c${s.n}_$_epoch'), surah: s, initialAyah: ayah)
        : AyahFlowView(key: ValueKey('f${s.n}_$_epoch'), surah: s, initialAyah: ayah);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _toggleChrome,
      child: NotificationListener<ScrollStartNotification>(
        onNotification: (_) {
          _hideChrome();
          return false;
        },
        child: view,
      ),
    );
  }

  Widget _modeChip(int i) {
    final sel = _mode == i;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: sel ? AppColors.gold : AppColors.bgMid.withValues(alpha: 0.92),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.cardBorder)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _setMode(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Center(
              child: Text(
                _modeLabels[i],
                style: TextStyle(
                  color: sel ? AppColors.bgDeep : AppColors.textLight,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _barIcon(String tooltip, Widget icon, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      padding: const EdgeInsets.all(5),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: icon,
      onPressed: onPressed,
    );
  }

  Widget _topBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_chrome,
        child: AnimatedOpacity(
          opacity: _chrome ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: Stack(
            children: [
              // خلفية متدرّجة لا تلتقط اللمس
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.bgDeep.withValues(alpha: 0.96),
                          AppColors.bgDeep.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const BackButton(color: AppColors.gold),
                        // اسم الرواية المعروضة (يظهر مع الأشرطة)
                        Expanded(
                          child: Center(
                            child: Text(
                              AppText.warsh ? 'رواية ورش عن نافع' : 'رواية حفص عن عاصم',
                              style: const TextStyle(color: AppColors.goldSoft, fontSize: 13),
                            ),
                          ),
                        ),
                        _barIcon('ورد القرآن', AppIcons.log(size: 34), () => _push(const WirdScreen())),
                        _barIcon(
                          'إعدادات القرآن',
                          AppIcons.settings(size: 34),
                          () => _push(const SettingsScreen(scope: SettingsScope.quran)),
                        ),
                        _barIcon(
                          'أنواع العرض',
                          Image.asset('assets/images/ic_types.webp',
                              width: 34, height: 34, filterQuality: FilterQuality.medium),
                          () => setState(() => _typesOpen = !_typesOpen),
                        ),
                        _barIcon(
                          'الفهرس والبحث',
                          Image.asset('assets/images/ic_index.webp',
                              width: 34, height: 34, filterQuality: FilterQuality.medium),
                          _openIndex,
                        ),
                      ],
                    ),
                    if (_typesOpen)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                        child: Row(
                          children: [
                            for (var i = 0; i < _modeLabels.length; i++)
                              Expanded(child: _modeChip(i)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // صفحة تملأ الشاشة بلا شريط عنوان؛ الأشرطة تظهر وتختفي بلمسة على الصفحة
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: AppBackground(
        child: SafeArea(
          child: FutureBuilder<void>(
            future: _pages,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: AppColors.gold));
              }
              return Stack(
                children: [
                  Positioned.fill(child: _content()),
                  _topBar(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
