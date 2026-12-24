// العلامات المرجعية (حمراء/زرقاء) — علامة واحدة لكل آية، تُحفظ على الجهاز.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Bookmarks extends ChangeNotifier {
  Bookmarks._();
  static final Bookmarks i = Bookmarks._();

  static const String _prefKey = 'quran_bookmarks';
  static const String _lastPageKey = 'quran_last_page';
  static const String _lastModeKey = 'quran_last_mode';
  static const String _dhikrTabKey = 'dhikr_last_tab';
  static const String _hadithTabKey = 'hadith_last_tab';
  static const String _siraChapterKey = 'sira_last_chapter';
  static const String _siraFontKey = 'sira_font_size';
  static const String red = 'red';
  static const String blue = 'blue';

  final Map<String, String> _marks = {};

  /// آخر صفحة مصحف قُرئت (0 = لم تُقرأ صفحة بعد).
  int lastPage = 0;

  /// آخر نوع عرض للقرآن: 0 بطاقات، 1 صفحة، 2 مصحف (الافتراضي: المصحف).
  int lastMode = 2;

  /// آخر جزء استُعمل في «الأذكار والمسبحة»: 0 مسبحة، 1 صباح، 2 مساء، 3 نوم (-1 = لم يُحفظ بعد).
  int lastDhikrTab = -1;

  /// آخر جزء في «الأحاديث والسيرة»: 0 أحاديث، 1 سيرة.
  int lastHadithTab = 0;

  /// آخر باب قُرئ من السيرة (-1 = لم يُقرأ شيء).
  int lastSiraChapter = -1;

  /// حجم خط قراءة السيرة (١٦–٣٤، الافتراضي ٢٠).
  double siraFontSize = 20;
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    lastPage = _prefs!.getInt(_lastPageKey) ?? 0;
    final m = _prefs!.getInt(_lastModeKey) ?? 2;
    lastMode = (m >= 0 && m <= 2) ? m : 2;
    final t = _prefs!.getInt(_dhikrTabKey) ?? -1;
    lastDhikrTab = (t >= 0 && t <= 3) ? t : -1;
    lastHadithTab = (_prefs!.getInt(_hadithTabKey) ?? 0) == 1 ? 1 : 0;
    lastSiraChapter = _prefs!.getInt(_siraChapterKey) ?? -1;
    siraFontSize = (_prefs!.getDouble(_siraFontKey) ?? 20).clamp(16.0, 34.0).toDouble();
    final raw = _prefs!.getString(_prefKey);
    if (raw == null) return;
    try {
      final decoded = json.decode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => _marks[k] = v.toString());
    } catch (_) {
      // بيانات تالفة: نبدأ من جديد دون انهيار
    }
  }

  void setLastPage(int page) {
    if (page == lastPage) return;
    lastPage = page;
    _prefs?.setInt(_lastPageKey, page);
  }

  void setLastHadithTab(int tab) {
    final t = tab == 1 ? 1 : 0;
    if (t == lastHadithTab) return;
    lastHadithTab = t;
    _prefs?.setInt(_hadithTabKey, t);
  }

  void setSiraFontSize(double size) {
    siraFontSize = size.clamp(16.0, 34.0).toDouble();
    _prefs?.setDouble(_siraFontKey, siraFontSize);
  }

  void setLastSiraChapter(int chapter) {
    if (chapter < 0 || chapter == lastSiraChapter) return;
    lastSiraChapter = chapter;
    _prefs?.setInt(_siraChapterKey, chapter);
  }

  void setLastDhikrTab(int tab) {
    if (tab < 0 || tab > 3 || tab == lastDhikrTab) return;
    lastDhikrTab = tab;
    _prefs?.setInt(_dhikrTabKey, tab);
  }

  void setLastMode(int mode) {
    if (mode < 0 || mode > 2 || mode == lastMode) return;
    lastMode = mode;
    _prefs?.setInt(_lastModeKey, mode);
  }

  /// "red" أو "blue" أو null (بلا علامة)
  String? colorOf(int surah, int ayah) => _marks['$surah:$ayah'];

  /// الضغط على نفس اللون يزيل العلامة، ولون آخر يستبدلها.
  void toggle(int surah, int ayah, String color) {
    final key = '$surah:$ayah';
    if (_marks[key] == color) {
      _marks.remove(key);
    } else {
      _marks[key] = color;
    }
    _prefs?.setString(_prefKey, json.encode(_marks));
    notifyListeners();
  }
}
