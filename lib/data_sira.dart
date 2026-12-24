// السيرة النبوية لابن هشام: الأبواب والفقرات من assets/data/sira.json.gz (تُبنى بـ tools/build_sira.py
// من مدونة OpenITI المفتوحة). كل مقطع نص بسابقة نوع: "h:" عنوان فرعي، "p:" فقرة، "v:" بيت (شطران بينهما TAB).
import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

class SiraEra {
  const SiraEra({required this.title, required this.from, required this.to});

  final String title;
  final int from; // رقم أول باب (من صفر)
  final int to; // رقم آخر باب (شاملًا)
}

class SiraChapter {
  const SiraChapter({required this.title, required this.blocks});

  final String title;
  final List<String> blocks;
}

/// نتيجة بحث: الباب والمقطع، ومقتطف حول موضع المطابقة (قبل/المطابَق/بعد).
class SiraHit {
  const SiraHit({
    required this.chapter,
    required this.block,
    required this.before,
    required this.match,
    required this.after,
  });

  final int chapter;
  final int block; // -1 = المطابقة في عنوان الباب
  final String before;
  final String match;
  final String after;
}

bool _isMark(int u) => (u >= 0x064B && u <= 0x065F) || u == 0x0670 || (u >= 0x06D6 && u <= 0x06ED);

/// يرجع رمز الحرف بعد التوحيد، أو 0 إن كان يُحذف (تشكيل أو تطويل).
int _fold(int u) {
  if (_isMark(u) || u == 0x0640) return 0;
  switch (u) {
    case 0x0622: // آ
    case 0x0623: // أ
    case 0x0625: // إ
    case 0x0671: // ٱ
      return 0x0627; // ا
    case 0x0649: // ى
    case 0x0626: // ئ
      return 0x064A; // ي
    case 0x0629: // ة
      return 0x0647; // ه
    case 0x0624: // ؤ
      return 0x0648; // و
  }
  return u;
}

/// تطبيع للبحث: يحذف التشكيل والتطويل ويوحّد الهمزات والياء والتاء المربوطة.
String siraNormalize(String s) {
  final b = StringBuffer();
  for (final u in s.codeUnits) {
    final c = _fold(u);
    if (c != 0) b.writeCharCode(c);
  }
  return b.toString();
}

class Sira extends ChangeNotifier {
  Sira._();
  static final Sira i = Sira._();

  List<SiraEra> eras = const [];
  List<SiraChapter> chapters = const [];
  bool failed = false;
  Future<void>? _loading;

  bool get isReady => chapters.isNotEmpty;

  /// يحمّل الكتاب مرة واحدة (نحو ٦٥٠ كيلوبايت مضغوطة). عند الفشل يمكن المحاولة لاحقًا.
  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final data = await rootBundle.load('assets/data/sira.json.gz');
      final bytes = gzip.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      final m = json.decode(utf8.decode(bytes)) as Map<String, dynamic>;
      eras = [
        for (final e in m['eras'] as List)
          SiraEra(
            title: (e as Map<String, dynamic>)['t'] as String,
            from: (e['a'] as num).toInt(),
            to: (e['z'] as num).toInt(),
          ),
      ];
      chapters = [
        for (final c in m['ch'] as List)
          SiraChapter(
            title: (c as Map<String, dynamic>)['t'] as String,
            blocks: [for (final b in c['b'] as List) b as String],
          ),
      ];
      failed = false;
    } catch (_) {
      eras = const [];
      chapters = const [];
      failed = true;
      _loading = null; // اسمح بإعادة المحاولة
    }
    notifyListeners();
  }

  List<List<String>>? _index; // مقاطع كل باب مطبّعة (بلا سابقة النوع)
  List<String>? _titleIndex;

  /// نص المقطع بلا سابقته (والبيت: شطراه بينهما مسافات).
  static String plainText(String block) =>
      block.length > 2 ? block.substring(2).replaceAll('\t', '   ') : '';

  void _ensureIndex() {
    if (_index != null) return;
    _index = [
      for (final c in chapters) [for (final b in c.blocks) siraNormalize(plainText(b))],
    ];
    _titleIndex = [for (final c in chapters) siraNormalize(c.title)];
  }

  /// موضع المطابقة في [original] لعبارة [query] (أو أول كلمة منها): [بداية، نهاية] أو null.
  List<int>? matchRange(String original, String query) {
    final q = siraNormalize(query.trim());
    if (q.isEmpty) return null;
    final text = StringBuffer();
    final map = <int>[];
    for (var k = 0; k < original.length; k++) {
      final c = _fold(original.codeUnitAt(k));
      if (c != 0) {
        text.writeCharCode(c);
        map.add(k);
      }
    }
    final t = text.toString();
    var at = t.indexOf(q);
    var len = q.length;
    if (at < 0) {
      final first = q.split(' ').firstWhere((w) => w.isNotEmpty, orElse: () => '');
      if (first.isEmpty) return null;
      at = t.indexOf(first);
      len = first.length;
    }
    if (at < 0) return null;
    final start = map[at];
    var end = map[at + len - 1] + 1;
    while (end < original.length && _isMark(original.codeUnitAt(end))) {
      end++;
    }
    return [start, end];
  }

  /// بحث في عناوين الأبواب ثم في كل المقاطع (كل الكلمات معًا)، حتى [limit] نتيجة.
  List<SiraHit> search(String query, {int limit = 100}) {
    final q = siraNormalize(query.trim());
    if (q.length < 2 || chapters.isEmpty) return const [];
    _ensureIndex();
    final tokens = q.split(' ').where((w) => w.isNotEmpty).toList();
    final hits = <SiraHit>[];
    for (var c = 0; c < chapters.length && hits.length < limit; c++) {
      final t = _titleIndex![c];
      if (tokens.every((w) => t.contains(w))) {
        hits.add(SiraHit(chapter: c, block: -1, before: '', match: chapters[c].title, after: ''));
      }
    }
    for (var c = 0; c < chapters.length && hits.length < limit; c++) {
      final nb = _index![c];
      for (var b = 0; b < nb.length && hits.length < limit; b++) {
        final n = nb[b];
        if (!tokens.every((w) => n.contains(w))) continue;
        final orig = plainText(chapters[c].blocks[b]);
        final r = matchRange(orig, query);
        if (r == null) {
          hits.add(SiraHit(chapter: c, block: b, before: '', match: '', after: orig));
          continue;
        }
        final from = (r[0] - 60).clamp(0, r[0]).toInt();
        final to = (r[1] + 90).clamp(r[1], orig.length).toInt();
        hits.add(SiraHit(
          chapter: c,
          block: b,
          before: (from > 0 ? '…' : '') + orig.substring(from, r[0]),
          match: orig.substring(r[0], r[1]),
          after: orig.substring(r[1], to) + (to < orig.length ? '…' : ''),
        ));
      }
    }
    return hits;
  }

  /// رقم الطور الذي يقع فيه الباب [chapter].
  int eraOf(int chapter) {
    for (var e = 0; e < eras.length; e++) {
      if (chapter >= eras[e].from && chapter <= eras[e].to) return e;
    }
    return 0;
  }
}
