// «الأحاديث والسيرة»: قسم واحد بشريط تبديل (الأحاديث | السيرة). السيرة: كتاب «السيرة النبوية» لابن هشام
// مرتّبًا في أطوار وأبواب، يُقرأ على ورقة بلون المصحف، ويُحفظ آخر باب قُرئ. فيه بحث في كل النص
// (يتجاهل التشكيل والهمزات) وتكبير الخط بمنزلق يُحفظ حجمه.
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'data_bookmarks.dart';
import 'data_repo.dart' show arDigits;
import 'data_sira.dart';
import 'screen_hadith.dart';
import 'theme_app.dart';

const List<String> _kTabs = ['الأحاديث', 'السيرة'];

const String _kSiraNote =
    'النص من «السيرة النبوية» لابن هشام (ت ٢١٣ هـ)، طبعة مصطفى السقا وآخرين، من مدونة OpenITI المفتوحة. '
    'هي رواية ابن هشام لسيرة ابن إسحاق، وفيها مرويات متفاوتة في الصحة؛ ويُرجع في صحيحها إلى أهل العلم.';

/// المسار إلى جزء من القسم (٠ أحاديث، ١ سيرة) بانتقال تلاشٍ قصير.
Route<void> hadithSiraRoute(int tab) {
  Bookmarks.i.setLastHadithTab(tab);
  final Widget screen = tab == 1 ? const SiraScreen() : const HadithListScreen();
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 160),
    reverseTransitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, __, ___) => screen,
    transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
  );
}

/// يفتح القسم من الرئيسية على آخر جزء استُعمل.
void openHadithSira(BuildContext context) {
  Navigator.of(context).push(hadithSiraRoute(Bookmarks.i.lastHadithTab));
}

class HadithSiraSwitcher extends StatelessWidget {
  const HadithSiraSwitcher({super.key, required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    return SectionTabs(
      labels: _kTabs,
      current: current,
      onSelect: (i) => Navigator.of(context).pushReplacement(hadithSiraRoute(i)),
    );
  }
}

class SiraScreen extends StatefulWidget {
  const SiraScreen({super.key});

  @override
  State<SiraScreen> createState() => _SiraScreenState();
}

class _SiraScreenState extends State<SiraScreen> {
  final TextEditingController _ctl = TextEditingController();
  String _q = '';

  @override
  void initState() {
    super.initState();
    Sira.i.ensureLoaded();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _open(int i, {int? block, String? query}) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SiraReaderScreen(index: i, initialBlock: block, highlight: query),
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: TextField(
        controller: _ctl,
        onChanged: (v) => setState(() => _q = v),
        style: const TextStyle(color: AppColors.textLight, fontSize: 16),
        decoration: InputDecoration(
          hintText: 'ابحث في السيرة (يتجاهل التشكيل والهمزات)',
          hintStyle: const TextStyle(color: AppColors.textMuted),
          prefixIcon: AppIcons.searchPrefix(),
          suffixIcon: _q.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  onPressed: () {
                    _ctl.clear();
                    setState(() => _q = '');
                  },
                ),
        ),
      ),
    );
  }

  Widget _results(Sira s) {
    final hits = s.search(_q);
    if (_q.trim().length < 2) {
      return const Center(
        child: Text('اكتب حرفين على الأقل', style: TextStyle(color: AppColors.textMuted)),
      );
    }
    if (hits.isEmpty) {
      return const Center(child: Text('لا نتائج', style: TextStyle(color: AppColors.textMuted)));
    }
    final capped = hits.length >= 100;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
      itemCount: hits.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              capped
                  ? 'أول ${arDigits(hits.length)} نتيجة، فضيّق البحث بكلمات أكثر'
                  : '${arDigits(hits.length)} نتيجة',
              style: const TextStyle(color: AppColors.goldSoft, fontSize: 13),
            ),
          );
        }
        final h = hits[i - 1];
        final title = s.chapters[h.chapter].title;
        return InkWell(
          onTap: () => _open(h.chapter, block: h.block >= 0 ? h.block : null, query: _q),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: AppDecor.glass(radius: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.block < 0 ? 'في عنوان باب' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.goldSoft, fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                if (h.block < 0)
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.textLight, fontSize: 16, fontWeight: FontWeight.bold))
                else
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(color: AppColors.textLight, fontSize: 15, height: 1.7),
                      children: [
                        TextSpan(text: h.before),
                        TextSpan(
                          text: h.match,
                          style: TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.bold,
                            backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                          ),
                        ),
                        TextSpan(text: h.after),
                      ],
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'السيرة النبوية',
      body: Column(
        children: [
          const HadithSiraSwitcher(current: 1),
          _searchField(),
          Expanded(
            child: ListenableBuilder(
              listenable: Sira.i,
              builder: (context, _) {
                final s = Sira.i;
                if (!s.isReady) {
                  return Center(
                    child: s.failed
                        ? const Text('تعذّر تحميل السيرة', style: TextStyle(color: AppColors.textMuted))
                        : const CircularProgressIndicator(color: AppColors.gold),
                  );
                }
                if (_q.isNotEmpty) return _results(s);
                final last = Bookmarks.i.lastSiraChapter;
                final hasLast = last >= 0 && last < s.chapters.length;
                // الطور المفتوح: طور آخر باب قُرئ، وإلا «مولده ونشأته»
                final openEra = hasLast ? s.eraOf(last) : 1;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
                  children: [
                    if (hasLast) ...[
                      _ContinueCard(title: s.chapters[last].title, onTap: () => _open(last)),
                      const SizedBox(height: 12),
                    ],
                    for (var e = 0; e < s.eras.length; e++) ...[
                      _EraTile(
                        era: s.eras[e],
                        chapters: s.chapters,
                        initiallyExpanded: e == openEra,
                        onOpen: (i) => _open(i),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        _kSiraNote,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.7),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(26)),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: AppDecor.glass(glow: true, radius: 26),
        child: Row(
          children: [
            const Icon(Icons.bookmark, color: AppColors.gold, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تابع القراءة',
                      style: TextStyle(color: AppColors.goldSoft, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textLight, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _EraTile extends StatelessWidget {
  const _EraTile({
    required this.era,
    required this.chapters,
    required this.initiallyExpanded,
    required this.onOpen,
  });

  final SiraEra era;
  final List<SiraChapter> chapters;
  final bool initiallyExpanded;
  final void Function(int) onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecor.glass(radius: 26),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          iconColor: AppColors.gold,
          collapsedIconColor: AppColors.gold,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          title: Text(era.title,
              style: const TextStyle(
                  color: AppColors.textLight, fontSize: 17, fontWeight: FontWeight.bold)),
          subtitle: Text('${arDigits(era.to - era.from + 1)} بابًا',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          children: [
            for (var i = era.from; i <= era.to && i < chapters.length; i++)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                onTap: () => onOpen(i),
                title: Text(
                  '${arDigits(i + 1)}. ${chapters[i].title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textLight, fontSize: 15, height: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SiraReaderScreen extends StatefulWidget {
  const SiraReaderScreen({super.key, required this.index, this.initialBlock, this.highlight});

  final int index;

  /// مقطع يبدأ العرض عنده (نتيجة بحث)، ويُظلَّل.
  final int? initialBlock;

  /// عبارة البحث لإبراز المطابقة داخل المقطع المظلَّل.
  final String? highlight;

  @override
  State<SiraReaderScreen> createState() => _SiraReaderScreenState();
}

class _SiraReaderScreenState extends State<SiraReaderScreen> {
  late double _size = Bookmarks.i.siraFontSize;

  @override
  void initState() {
    super.initState();
    Bookmarks.i.setLastSiraChapter(widget.index);
  }

  void _go(int i) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 160),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, __, ___) => SiraReaderScreen(index: i),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  TextStyle get _bodyStyle => TextStyle(color: AppColors.ink, fontSize: _size, height: 1.95);
  TextStyle get _verseStyle => TextStyle(color: AppColors.ink, fontSize: _size - 1, height: 1.9);

  void _openFontSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgMid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('حجم الخط',
                      style: TextStyle(color: AppColors.gold, fontSize: 18)),
                  const Spacer(),
                  Text(arDigits(_size.round()),
                      style: const TextStyle(color: AppColors.textLight, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Text('أ', style: TextStyle(color: AppColors.textLight, fontSize: 15)),
                  Expanded(
                    child: Slider(
                      value: _size,
                      min: 16,
                      max: 34,
                      divisions: 18,
                      activeColor: AppColors.gold,
                      onChanged: (v) {
                        setState(() => _size = v);
                        setSheet(() {});
                      },
                      onChangeEnd: Bookmarks.i.setSiraFontSize,
                    ),
                  ),
                  const Text('أ', style: TextStyle(color: AppColors.textLight, fontSize: 28)),
                ],
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: AppDecor.paper(radius: 12),
                child: Text(
                  'قال ابن إسحاق: ولد رسول الله صلى الله عليه وسلم يوم الاثنين، عام الفيل',
                  textAlign: TextAlign.justify,
                  style: _bodyStyle,
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () {
                    setState(() => _size = 20);
                    setSheet(() {});
                    Bookmarks.i.setSiraFontSize(20);
                  },
                  child: const Text('الحجم الافتراضي', style: TextStyle(color: AppColors.gold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// يعرض فقرة وفي المقطع المظلَّل يُبرز المطابقة بلون مميِّز.
  Widget _paragraph(String text, {required bool target}) {
    final q = widget.highlight;
    final r = (target && q != null) ? Sira.i.matchRange(text, q) : null;
    if (r == null) {
      return Text(text, textAlign: TextAlign.justify, style: _bodyStyle);
    }
    return Text.rich(
      TextSpan(
        style: _bodyStyle,
        children: [
          TextSpan(text: text.substring(0, r[0])),
          TextSpan(
            text: text.substring(r[0], r[1]),
            style: TextStyle(
              color: AppColors.inkGold,
              fontWeight: FontWeight.bold,
              backgroundColor: AppColors.gold.withValues(alpha: 0.28),
            ),
          ),
          TextSpan(text: text.substring(r[1])),
        ],
      ),
      textAlign: TextAlign.justify,
    );
  }

  Widget _block(String b, {required bool target}) {
    Widget child;
    if (b.startsWith('h:')) {
      child = Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(
          b.substring(2),
          textAlign: TextAlign.center,
          style: TextStyle(
              color: AppColors.inkGold,
              fontSize: _size - 2,
              fontWeight: FontWeight.bold,
              height: 1.7),
        ),
      );
    } else if (b.startsWith('v:')) {
      final parts = b.substring(2).split('\t');
      child = Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(parts[0], textAlign: TextAlign.center, style: _verseStyle)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(parts.length > 1 ? parts[1] : '',
                  textAlign: TextAlign.center, style: _verseStyle),
            ),
          ],
        ),
      );
    } else {
      child = Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: _paragraph(b.length > 2 ? b.substring(2) : '', target: target),
      );
    }
    if (!target) return child;
    // المقطع الذي جاء منه البحث: خلفية خفيفة
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Sira.i;
    if (widget.index < 0 || widget.index >= s.chapters.length) {
      return const AppScaffold(
        title: 'السيرة النبوية',
        body: Center(child: Text('الباب غير موجود', style: TextStyle(color: AppColors.textMuted))),
      );
    }
    final ch = s.chapters[widget.index];
    final era = s.eras[s.eraOf(widget.index)];
    final total = s.chapters.length;
    final targetBlock = widget.initialBlock;
    final startAt = targetBlock != null && targetBlock >= 0 && targetBlock < ch.blocks.length
        ? targetBlock + 1
        : 0;
    return AppScaffold(
      title: 'السيرة النبوية',
      actions: [
        IconButton(
          tooltip: 'حجم الخط',
          icon: const Icon(Icons.format_size, color: AppColors.gold),
          onPressed: _openFontSheet,
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(era.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.goldSoft, fontSize: 13)),
                ),
                Text('الباب ${arDigits(widget.index + 1)} من ${arDigits(total)}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              clipBehavior: Clip.antiAlias,
              decoration: AppDecor.paper(radius: 10),
              child: ScrollablePositionedList.builder(
                initialScrollIndex: startAt,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: ch.blocks.length + 2,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.inkGold),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        ch.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.inkGold,
                            fontSize: _size + 1,
                            fontWeight: FontWeight.bold,
                            height: 1.6),
                      ),
                    );
                  }
                  if (i == ch.blocks.length + 1) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        _kSiraNote,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.inkGold.withValues(alpha: 0.85),
                            fontSize: 11.5,
                            height: 1.7),
                      ),
                    );
                  }
                  return _block(ch.blocks[i - 1], target: targetBlock != null && i - 1 == targetBlock);
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: Row(
              children: [
                if (widget.index > 0)
                  TextButton.icon(
                    onPressed: () => _go(widget.index - 1),
                    icon: const Icon(Icons.chevron_right, color: AppColors.gold),
                    label: const Text('الباب السابق', style: TextStyle(color: AppColors.textLight)),
                  ),
                const Spacer(),
                if (widget.index < total - 1)
                  TextButton.icon(
                    onPressed: () => _go(widget.index + 1),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.chevron_left, color: AppColors.gold),
                    label: const Text('الباب التالي', style: TextStyle(color: AppColors.textLight)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
