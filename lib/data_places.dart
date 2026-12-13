// أسماء الأماكن دون إنترنت: نحوّل إحداثيات المستخدم إلى «قرب فريانة، تونس» من قائمة مدن مضمّنة
// (assets/data/places.tsv.gz، بيانات GeoNames بترخيص CC BY 4.0، تُبنى بـ tools/build_places.py).
// لا يُرسَل موقع أي مستخدم إلى أي خادم.
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import 'data_repo.dart' show arDigits;

class _Place {
  const _Place(this.name, this.lat, this.lng, this.cc, this.arabic);

  final String name;
  final double lat;
  final double lng;
  final String cc;
  final bool arabic; // هل الاسم بالعربية (وإلا لاتيني)
}

class Places {
  static List<_Place> _list = const [];
  static final Map<String, String> _countries = {};
  static Future<void>? _loading;

  static bool get isReady => _list.isNotEmpty;

  /// يحمّل القائمة مرة واحدة (نحو ٣٤ ألف مدينة). عند الفشل يمكن المحاولة لاحقًا.
  static Future<void> ensureLoaded() {
    return _loading ??= _load().whenComplete(() {
      if (_list.isEmpty) _loading = null; // فشل التحميل: اسمح بإعادة المحاولة
    });
  }

  static Future<void> _load() async {
    try {
      final data = await rootBundle.load('assets/data/places.tsv.gz');
      final bytes = gzip.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      final out = <_Place>[];
      for (final line in utf8.decode(bytes).split('\n')) {
        if (line.isEmpty) continue;
        final f = line.split('\t');
        if (line.codeUnitAt(0) == 0x40) {
          // @CC<TAB>اسم الدولة
          if (f.length >= 2) _countries[f[0].substring(1)] = f[1];
          continue;
        }
        if (f.length < 4) continue;
        final la = double.tryParse(f[1]);
        final lo = double.tryParse(f[2]);
        if (la == null || lo == null) continue;
        final c = f[0].codeUnitAt(0);
        out.add(_Place(f[0], la, lo, f[3], c >= 0x0621 && c <= 0x064A));
      }
      _list = out;
    } catch (_) {
      _list = const [];
    }
  }

  static double _km(double la, double lo, _Place p, double cosLat) {
    var dlo = p.lng - lo;
    if (dlo > 180) dlo -= 360;
    if (dlo < -180) dlo += 360;
    final dx = dlo * cosLat;
    final dy = p.lat - la;
    return math.sqrt(dx * dx + dy * dy) * 111.2;
  }

  /// وصف المكان بالعربية («تونس، تونس» أو «قرب فريانة، تونس» أو «نحو ٣٥٠ كم من …»)،
  /// أو null إن لم تُحمَّل القائمة. نفضّل مدينة باسم عربي قريبة (≤ ٦٠ كم) على اسم لاتيني.
  static String? describe(double la, double lo) {
    if (_list.isEmpty) return null;
    final cosLat = math.cos(la * math.pi / 180.0);
    _Place? best;
    var bestD = double.infinity;
    _Place? bestAr;
    var bestArD = double.infinity;
    for (final p in _list) {
      final d = _km(la, lo, p, cosLat);
      if (d < bestD) {
        bestD = d;
        best = p;
      }
      if (p.arabic && d < bestArD) {
        bestArD = d;
        bestAr = p;
      }
    }
    if (best == null) return null;

    var pick = best;
    var dist = bestD;
    if (!best.arabic && bestAr != null && bestArD <= 60) {
      pick = bestAr;
      dist = bestArD;
    }
    final country = _countries[pick.cc] ?? '';
    final base = (country.isEmpty || country == pick.name) ? pick.name : '${pick.name}، $country';
    if (dist > 100) {
      final n = (dist / 10).round() * 10;
      return 'نحو ${arDigits(n)} كم من $base';
    }
    return dist > 10 ? 'قرب $base' : base;
  }
}
