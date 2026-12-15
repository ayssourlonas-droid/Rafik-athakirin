// «الأحاديث والسيرة»: قسم واحد بشريط تبديل (الأحاديث | السيرة). السيرة: كتاب «السيرة النبوية» لابن هشام
// مرتّبًا في أطوار وأبواب، يُقرأ على ورقة بلون المصحف، ويُحفظ آخر باب قُرئ.
import 'package:flutter/material.dart';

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
  @override
  void initState() {
    super.initState();
    Sira.i.ensureLoaded();
  }

  void _open(int i) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SiraReaderScreen(index: i)));
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'السيرة النبوية',
      body: Column(
        children: [
          const HadithSiraSwitcher(current: 1),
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
                        onOpen: _open,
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
  final ValueChanged<int> onOpen;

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
  const SiraReaderScreen({super.key, required this.index});

  final int index;

  @override
  State<SiraReaderScreen> createState() => _SiraReaderScreenState();
}

class _SiraReaderScreenState extends State<SiraReaderScreen> {
  static const TextStyle _bodyStyle = TextStyle(color: AppColors.ink, fontSize: 20, height: 1.95);
  static const TextStyle _verseStyle = TextStyle(color: AppColors.ink, fontSize: 19, height: 1.9);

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

  Widget _block(String b) {
    if (b.startsWith('h:')) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(
          b.substring(2),
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: AppColors.inkGold, fontSize: 18, fontWeight: FontWeight.bold, height: 1.7),
        ),
      );
    }
    if (b.startsWith('v:')) {
      final parts = b.substring(2).split('\t');
      return Padding(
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
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(b.length > 2 ? b.substring(2) : '', textAlign: TextAlign.justify, style: _bodyStyle),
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
    return AppScaffold(
      title: 'السيرة النبوية',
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
              child: ListView.builder(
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
                        style: const TextStyle(
                            color: AppColors.inkGold,
                            fontSize: 21,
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
                            color: AppColors.inkGold.withValues(alpha: 0.85), fontSize: 11.5, height: 1.7),
                      ),
                    );
                  }
                  return _block(ch.blocks[i - 1]);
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
