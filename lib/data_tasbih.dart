// المسبحة: الذكر الحالي والعدّ والدورات والمجاميع، تُحفظ على الجهاز.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Dhikr {
  const Dhikr(this.id, this.text, this.short, this.target);
  final String id;
  final String text; // النص الكامل
  final String short; // اسم مختصر للشريحة
  final int target; // 0 = عدّ مفتوح
}

const List<Dhikr> kDhikrs = [
  Dhikr('subhan', 'سبحان الله', 'سبحان الله', 33),
  Dhikr('hamd', 'الحمد لله', 'الحمد لله', 33),
  Dhikr('akbar', 'الله أكبر', 'الله أكبر', 34),
  Dhikr('tahlil', 'لا إله إلا الله', 'لا إله إلا الله', 100),
  Dhikr('istighfar', 'أستغفر الله', 'أستغفر الله', 100),
  Dhikr('salawat', 'اللهم صلِّ وسلِّم على نبينا محمد', 'الصلاة على النبي', 100),
  Dhikr('subhan_hamd', 'سبحان الله وبحمده', 'سبحان الله وبحمده', 100),
  Dhikr('hawqala', 'لا حول ولا قوة إلا بالله', 'الحوقلة', 100),
  Dhikr('tabarak', 'تبارك الله', 'تبارك الله', 100),
  Dhikr('free', 'تسبيح حر', 'عدّ حر', 0),
];

enum TasbihEvent { tick, roundDone, stepDone, allDone }

/// حالة ما قبل ضغطة واحدة، يُرجَع إليها بالتراجع (حتى لو أكملت الضغطة دورة أو مرحلة).
class _Snap {
  const _Snap(this.key, this.count, this.seqIndex, this.rounds, this.dhikrId, this.total,
      this.today, this.dayKey, this.iso);
  final String key;
  final int count;
  final int seqIndex;
  final int rounds;
  final String dhikrId;
  final int total;
  final int today;
  final String dayKey;
  final String iso; // يوم الضغطة بصيغة yyyy-mm-dd (مفتاح سجل الأيام)
}

/// يوم واحد من سجل التسبيح: مجموعه وتفصيله حسب الذكر.
class TasbihDay {
  const TasbihDay(this.date, this.total, this.byDhikr);
  final DateTime date;
  final int total;
  final Map<String, int> byDhikr; // معرّف الذكر ← عدد التسبيحات
}

class Tasbih extends ChangeNotifier {
  Tasbih._();
  static final Tasbih i = Tasbih._();

  static const String afterPrayerId = 'after_prayer';
  static const List<String> _seq = ['subhan', 'hamd', 'akbar']; // ٣٣ ثم ٣٣ ثم ٣٤
  static const List<int> _seqTargets = [33, 33, 34];
  static const String _prefKey = 'tasbih_state';
  static const int _keepDays = 120; // أقدم من هذا يُحذف من السجل

  SharedPreferences? _prefs;
  String currentId = 'subhan';
  int seqIndex = 0;
  bool vibrate = true;
  bool sound = true;
  bool volumeKeys = false; // العدّ بأزرار رفع/خفض الصوت أثناء فتح المسبحة
  bool keysScreenOff = false; // استمرار العدّ بالأزرار والشاشة مطفأة (خدمة أمامية، تجريبي)
  bool keysSpeak = false; // نطق الذكر بصوت مسموع عند كل ضغطة بالأزرار
  bool keepAwake = false; // إبقاء الشاشة مضاءة أثناء المسبحة
  static const int maxCustoms = 12;
  final List<Dhikr> _customs = [];
  final Map<String, int> _count = {};
  final Map<String, int> _rounds = {};
  final Map<String, int> _total = {};
  final Map<String, int> _target = {};
  String _todayKey = '';
  String _todayIso = '';
  int _today = 0;
  final Map<String, Map<String, int>> _hist = {}; // yyyy-mm-dd ← {معرّف الذكر: العدد}

  // سجل التراجع في الذاكرة فقط؛ يُمسح عند تغيير الذكر أو التصفير أو تعديل الهدف
  static const int _maxHistory = 300;
  final List<_Snap> _history = [];
  Timer? _saveTimer;

  bool get canUndo => _history.isNotEmpty;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_prefKey);
    if (raw == null) return;
    try {
      final m = json.decode(raw) as Map<String, dynamic>;
      final rawCustoms = m['customs'];
      if (rawCustoms is List) {
        for (final c in rawCustoms) {
          if (c is Map && c['id'] is String && c['t'] is String && _customs.length < maxCustoms) {
            final tg = c['n'] is int ? c['n'] as int : 0;
            _customs.add(_makeCustom(c['id'] as String, c['t'] as String, tg));
          }
        }
      }
      final cur = m['cur'] as String? ?? 'subhan';
      currentId = (cur == afterPrayerId || all.any((d) => d.id == cur)) ? cur : 'subhan';
      seqIndex = ((m['seq'] as int?) ?? 0).clamp(0, _seq.length - 1).toInt();
      vibrate = m['vib'] as bool? ?? true;
      sound = m['snd'] as bool? ?? true;
      volumeKeys = m['vk'] as bool? ?? false;
      keysScreenOff = m['vko'] as bool? ?? false;
      keysSpeak = m['vks'] as bool? ?? false;
      keepAwake = m['kaw'] as bool? ?? false;
      _fill(_count, m['count']);
      _fill(_rounds, m['rounds']);
      _fill(_total, m['total']);
      _fill(_target, m['target']);
      _todayKey = m['dayKey'] as String? ?? '';
      _today = (m['today'] as int?) ?? 0;
      final h = m['hist'];
      if (h is Map) {
        h.forEach((k, v) {
          if (v is! Map) return;
          final inner = <String, int>{};
          v.forEach((a, b) {
            if (b is int && b > 0) inner[a.toString()] = b;
          });
          if (inner.isNotEmpty) _hist[k.toString()] = inner;
        });
      }
    } catch (_) {
      // بيانات تالفة: نبدأ من جديد دون انهيار
    }
  }

  static void _fill(Map<String, int> out, dynamic v) {
    if (v is Map) {
      v.forEach((k, x) {
        if (x is int) out[k.toString()] = x;
      });
    }
  }

  // الضغطات السريعة لا تكتب الحالة كلها في كل لمسة؛ نؤجّل الحفظ نصف ثانية،
  // ونفرّغه فورًا عند مغادرة الشاشة أو إيقاف التطبيق (flush).
  void _saveSoon() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _save);
  }

  void flush() {
    if (_saveTimer?.isActive ?? false) _save();
  }

  void _save() {
    _saveTimer?.cancel();
    _prefs?.setString(
      _prefKey,
      json.encode({
        'cur': currentId,
        'seq': seqIndex,
        'vib': vibrate,
        'snd': sound,
        'vk': volumeKeys,
        'vko': keysScreenOff,
        'vks': keysSpeak,
        'kaw': keepAwake,
        'customs': [
          for (final d in _customs) {'id': d.id, 't': d.text, 'n': d.target},
        ],
        'count': _count,
        'rounds': _rounds,
        'total': _total,
        'target': _target,
        'dayKey': _todayKey,
        'today': _today,
        'hist': _hist,
      }),
    );
  }

  void _rollDay() {
    final n = DateTime.now();
    final k = '${n.year}-${n.month}-${n.day}';
    if (k != _todayKey) {
      _todayKey = k;
      _today = 0;
    }
    _todayIso = _iso(n);
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // يزيد أو ينقص عدّ ذكر في يوم من السجل، ويحذف الأقدم من _keepDays يومًا
  void _bump(String iso, String id, int delta) {
    final m = _hist.putIfAbsent(iso, () => <String, int>{});
    final v = (m[id] ?? 0) + delta;
    if (v > 0) {
      m[id] = v;
    } else {
      m.remove(id);
    }
    if (m.isEmpty) _hist.remove(iso);
    if (delta > 0 && _hist.length > _keepDays) {
      final keys = _hist.keys.toList()..sort();
      while (keys.length > _keepDays) {
        _hist.remove(keys.removeAt(0));
      }
    }
  }

  /// سجل آخر [days] يومًا (الأحدث أولًا، ويشمل اليوم الحالي والأيام الفارغة).
  List<TasbihDay> history({int days = 60}) {
    _rollDay();
    final now = DateTime.now();
    final out = <TasbihDay>[];
    for (var i = 0; i < days; i++) {
      final d = DateTime(now.year, now.month, now.day - i);
      final by = Map<String, int>.from(_hist[_iso(d)] ?? const <String, int>{});
      final total = i == 0 ? _today : by.values.fold<int>(0, (a, b) => a + b);
      out.add(TasbihDay(d, total, by));
    }
    return out;
  }

  /// اسم الذكر للعرض في السجل (أو «ذكر محذوف» إن حُذف).
  String nameOf(String id) {
    for (final d in all) {
      if (d.id == id) return d.short;
    }
    return 'ذكر محذوف';
  }

  // ───────── الحالة الحالية ─────────
  bool get isSequence => currentId == afterPrayerId;
  int get seqLength => _seq.length;
  String get _stateKey => isSequence ? 'seq' : currentId;

  List<Dhikr> get all => [...kDhikrs, ..._customs];
  bool isCustom(String id) => _customs.any((d) => d.id == id);

  Dhikr _byId(String id) => all.firstWhere((d) => d.id == id, orElse: () => kDhikrs.first);

  static Dhikr _makeCustom(String id, String text, int target) {
    final short = text.length > 18 ? '${text.substring(0, 17)}…' : text;
    return Dhikr(id, text, short, target < 0 ? 0 : target);
  }

  /// يضيف ذكرًا بنصك ويختاره. false إن كان النص فارغًا أو طويلًا أو بلغت الحد الأقصى.
  bool addCustom(String text, int target) {
    final t = text.trim();
    if (t.isEmpty || t.length > 60 || _customs.length >= maxCustoms) return false;
    final id = 'c${DateTime.now().millisecondsSinceEpoch}';
    _customs.add(_makeCustom(id, t, target));
    currentId = id;
    _history.clear();
    _save();
    notifyListeners();
    return true;
  }

  void removeCustom(String id) {
    _customs.removeWhere((d) => d.id == id);
    _count.remove(id);
    _rounds.remove(id);
    _total.remove(id);
    _target.remove(id);
    if (currentId == id) currentId = 'subhan';
    _history.clear();
    _save();
    notifyListeners();
  }

  Dhikr get active => _byId(isSequence ? _seq[seqIndex] : currentId);
  int get target => isSequence ? _seqTargets[seqIndex] : (_target[currentId] ?? active.target);
  int get count => _count[_stateKey] ?? 0;
  int get rounds => _rounds[_stateKey] ?? 0;
  int get total => _total[active.id] ?? 0;
  int get today {
    _rollDay();
    return _today;
  }

  // ───────── الأفعال ─────────
  void select(String id) {
    if (id == currentId) return;
    currentId = id;
    _history.clear();
    _save();
    notifyListeners();
  }

  TasbihEvent tap() {
    _rollDay();
    final key = _stateKey;
    final d = active;
    _history.add(_Snap(key, _count[key] ?? 0, seqIndex, _rounds[key] ?? 0, d.id,
        _total[d.id] ?? 0, _today, _todayKey, _todayIso));
    if (_history.length > _maxHistory) _history.removeAt(0);
    var c = (_count[key] ?? 0) + 1;
    _total[d.id] = (_total[d.id] ?? 0) + 1;
    _today++;
    _bump(_todayIso, d.id, 1);
    var event = TasbihEvent.tick;
    final t = target;
    if (t > 0 && c >= t) {
      c = 0;
      if (isSequence) {
        if (seqIndex < _seq.length - 1) {
          seqIndex++;
          event = TasbihEvent.stepDone;
        } else {
          seqIndex = 0;
          _rounds[key] = (_rounds[key] ?? 0) + 1;
          event = TasbihEvent.allDone;
        }
      } else {
        _rounds[key] = (_rounds[key] ?? 0) + 1;
        event = TasbihEvent.roundDone;
      }
    }
    _count[key] = c;
    _saveSoon();
    notifyListeners();
    return event;
  }

  void setVolumeKeys(bool v) {
    volumeKeys = v;
    _save();
    notifyListeners();
  }

  void setKeysScreenOff(bool v) {
    keysScreenOff = v;
    _save();
    notifyListeners();
  }

  void setKeysSpeak(bool v) {
    keysSpeak = v;
    _save();
    notifyListeners();
  }

  void setKeepAwake(bool v) {
    keepAwake = v;
    _save();
    notifyListeners();
  }

  /// يتراجع عن آخر ضغطة، ويعبر حدود الدورة والمرحلة (يعيد العدّ والدورات والمرحلة معًا).
  void undo() {
    if (_history.isEmpty) return;
    final s = _history.removeLast();
    _count[s.key] = s.count;
    _rounds[s.key] = s.rounds;
    _total[s.dhikrId] = s.total;
    _bump(s.iso, s.dhikrId, -1);
    if (s.key == 'seq') seqIndex = s.seqIndex;
    _rollDay();
    if (_todayKey == s.dayKey) _today = s.today; // إن تغيّر اليوم بعد الضغطة فلا نمسّ عدّاد اليوم الجديد
    _saveSoon();
    notifyListeners();
  }

  void reset() {
    _count[_stateKey] = 0;
    _rounds[_stateKey] = 0;
    if (isSequence) seqIndex = 0;
    _history.clear();
    _save();
    notifyListeners();
  }

  void setTarget(int t) {
    if (isSequence) return;
    final v = t < 0 ? 0 : t;
    _target[currentId] = v;
    if (v > 0 && count >= v) _count[currentId] = 0;
    _history.clear();
    _save();
    notifyListeners();
  }

  void toggleSound() {
    sound = !sound;
    _save();
    notifyListeners();
  }

  void toggleVibrate() {
    vibrate = !vibrate;
    _save();
    notifyListeners();
  }
}
