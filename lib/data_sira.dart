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

  /// رقم الطور الذي يقع فيه الباب [chapter].
  int eraOf(int chapter) {
    for (var e = 0; e < eras.length; e++) {
      if (chapter >= eras[e].from && chapter <= eras[e].to) return e;
    }
    return 0;
  }
}
