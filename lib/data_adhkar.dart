// الأذكار (حصن المسلم): النصوص من assets/data/adhkar.json (تُبنى بـ tools/build_adhkar.py بعد مقارنة
// مصادر مستقلة)، وتقدّم اليوم (ما عُدّ من كل ذكر) محفوظ على الهاتف ويُصفَّر مع بداية كل يوم.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

class DhikrItem {
  const DhikrItem({required this.text, required this.count, required this.fadl, required this.source});

  final String text;
  final int count; // عدد التكرار
  final String fadl; // فضل الذكر (قد يكون فارغًا)
  final String source; // المصدر/الراوي (قد يكون فارغًا)
}

class DhikrCategory {
  const DhikrCategory({required this.id, required this.title, required this.items});

  final String id; // morning | evening | sleep
  final String title;
  final List<DhikrItem> items;
}

class Adhkar extends ChangeNotifier {
  Adhkar._();
  static final Adhkar i = Adhkar._();

  static const String _kDay = 'adhkar_day';
  static String _kCounts(String id) => 'adhkar_counts_$id';

  List<DhikrCategory> categories = const [];
  bool failed = false;

  final Map<String, List<int>> _done = {};
  SharedPreferences? _prefs;
  Future<void>? _loading;
  String _day = '';

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// يحمّل النصوص مرة واحدة، ويُصفّر التقدّم إن بدأ يوم جديد منذ آخر استعمال.
  Future<void> ensureLoaded() async {
    await (_loading ??= _load());
    if (categories.isNotEmpty && _day != _today()) _restore();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/data/adhkar.json');
      final data = json.decode(raw) as Map<String, dynamic>;
      categories = [
        for (final c in data['cats'] as List)
          DhikrCategory(
            id: (c as Map<String, dynamic>)['id'] as String,
            title: c['title'] as String,
            items: [
              for (final x in c['items'] as List)
                DhikrItem(
                  text: (x as Map<String, dynamic>)['t'] as String,
                  count: ((x['n'] as num?) ?? 1).toInt().clamp(1, 1000).toInt(),
                  fadl: (x['d'] as String?) ?? '',
                  source: (x['r'] as String?) ?? '',
                ),
            ],
          ),
      ];
      failed = false;
    } catch (_) {
      categories = const [];
      failed = true;
      _loading = null; // اسمح بإعادة المحاولة
    }
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }
    if (categories.isNotEmpty) _restore();
    notifyListeners();
  }

  void _restore() {
    final today = _today();
    final p = _prefs;
    final sameDay = p != null && p.getString(_kDay) == today;
    if (p != null && !sameDay) {
      for (final c in categories) {
        p.remove(_kCounts(c.id));
      }
      p.setString(_kDay, today);
    }
    for (final c in categories) {
      final saved = sameDay ? p?.getString(_kCounts(c.id)) : null;
      final parsed = saved == null || saved.isEmpty
          ? <int>[]
          : saved.split(',').map((e) => int.tryParse(e) ?? 0).toList();
      _done[c.id] = [
        for (var k = 0; k < c.items.length; k++)
          (k < parsed.length ? parsed[k] : 0).clamp(0, c.items[k].count).toInt(),
      ];
    }
    _day = today;
    notifyListeners();
  }

  DhikrCategory? byId(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  int doneOf(String id, int index) {
    final l = _done[id];
    return (l != null && index < l.length) ? l[index] : 0;
  }

  /// عدد الأذكار المكتملة اليوم في القسم.
  int completed(String id) {
    final c = byId(id);
    if (c == null) return 0;
    var n = 0;
    for (var k = 0; k < c.items.length; k++) {
      if (doneOf(id, k) >= c.items[k].count) n++;
    }
    return n;
  }

  /// أول ذكر غير مكتمل بعد [from] (أو null إن لم يبق شيء).
  int? nextPending(String id, {required int from}) {
    final c = byId(id);
    if (c == null) return null;
    for (var k = from + 1; k < c.items.length; k++) {
      if (doneOf(id, k) < c.items[k].count) return k;
    }
    return null;
  }

  void tap(String id, int index) {
    final c = byId(id);
    final l = _done[id];
    if (c == null || l == null || index >= l.length) return;
    if (l[index] >= c.items[index].count) return;
    l[index]++;
    _persist(id);
    notifyListeners();
  }

  void resetCategory(String id) {
    final l = _done[id];
    if (l == null) return;
    for (var k = 0; k < l.length; k++) {
      l[k] = 0;
    }
    _persist(id);
    notifyListeners();
  }

  void _persist(String id) {
    _prefs?.setString(_kCounts(id), (_done[id] ?? const <int>[]).join(','));
  }
}
