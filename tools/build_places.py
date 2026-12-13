#!/usr/bin/env python3
"""يبني assets/data/places.tsv.gz: مدن العالم (≥ 15 ألف نسمة) بأسماء عربية، لتحويل إحداثيات المستخدم
إلى «قرب <مدينة>، <بلد>» دون إنترنت ودون إرسال موقع أحد إلى أي خادم.

المصدر: GeoNames (CC BY 4.0) عبر حزمة geonamescache، وأسماء الدول من pycountry.
تشغيل:  pip install geonamescache pycountry && python3 tools/build_places.py assets/data/places.tsv.gz
الترخيص: بيانات GeoNames بترخيص CC BY 4.0 (يجب ذكر المصدر: geonames.org).
"""
import gettext
import gzip
import re
import sys
import unicodedata

import geonamescache
import pycountry

OUT = sys.argv[1] if len(sys.argv) > 1 else "places.tsv.gz"

# حروف عربية فصيحة فقط (نستبعد حروف الفارسية والأردية: پ چ ژ گ ک ی ھ ہ ے ...)
PURE = re.compile(r"^[\u0621-\u063A\u0641-\u064A\u064B-\u0652 \-]+$")
MARKS = re.compile(r"[\u064B-\u0652\u0640]")


def strip_marks(s: str) -> str:
    return MARKS.sub("", s)


def best_arabic(alts):
    cands = []
    for n in alts:
        n = n.strip()
        if 2 <= len(n) <= 28 and PURE.match(n):
            cands.append(strip_marks(n))
    if not cands:
        return None
    # الأقدم ترتيبًا في GeoNames غالبًا هو الأشهر؛ نفضّل الصيغ الأقصر عند التعادل في أولها
    return cands[0]



# أسماء مختصرة مألوفة بدل الأسماء الرسمية الطويلة أو غير المترجمة
COUNTRY_OVERRIDES = {
    "AE": "الإمارات", "SY": "سوريا", "TR": "تركيا", "IR": "إيران", "PS": "فلسطين",
    "KR": "كوريا الجنوبية", "KP": "كوريا الشمالية", "CD": "الكونغو الديمقراطية",
    "CF": "أفريقيا الوسطى", "DO": "الدومينيكان", "LA": "لاوس", "VA": "الفاتيكان",
    "XK": "كوسوفو", "VC": "سانت فنسنت والغرينادين", "TC": "جزر تركس وكايكوس",
    "VG": "جزر فيرجن البريطانية", "VI": "جزر فيرجن الأمريكية", "FM": "ميكرونيزيا",
    "FK": "جزر فوكلاند", "SH": "سانت هيلينا", "SJ": "سفالبارد", "PM": "سان بيير وميكلون",
    "MF": "سان مارتن", "SX": "سينت مارتن", "BQ": "الكاريبي الهولندي", "GS": "جورجيا الجنوبية",
    "TF": "الأقاليم الفرنسية الجنوبية", "MP": "جزر ماريانا الشمالية", "PG": "بابوا غينيا الجديدة",
    "RU": "روسيا", "US": "الولايات المتحدة", "GB": "بريطانيا", "VN": "فيتنام", "TZ": "تنزانيا",
    "BO": "بوليفيا", "VE": "فنزويلا", "MD": "مولدوفا", "MK": "مقدونيا الشمالية", "CZ": "التشيك",
    "SZ": "إسواتيني", "CV": "الرأس الأخضر", "BN": "بروناي", "TW": "تايوان", "HK": "هونغ كونغ", "MO": "ماكاو",
    "SA": "السعودية", "YE": "اليمن", "IQ": "العراق", "LY": "ليبيا", "EG": "مصر", "SD": "السودان",
}

gc = geonamescache.GeonamesCache()
cities = gc.get_cities()

tr = gettext.translation("iso3166-1", pycountry.LOCALES_DIR, languages=["ar"], fallback=True)
country_ar = {}
for c in pycountry.countries:
    name = getattr(c, "common_name", None) or c.name
    t = tr.gettext(name)
    if t == name:
        t = tr.gettext(c.name)
    t = strip_marks(t)
    if "،" in t:  # «الكونغو، جمهورية…» -> الجزء الأول
        t = t.split("،")[0].strip()
    country_ar[c.alpha_2] = COUNTRY_OVERRIDES.get(c.alpha_2, t)

country_ar.update(COUNTRY_OVERRIDES)  # يشمل رموزًا لا تعرفها pycountry مثل XK

rows = []
latin = 0
for c in cities.values():
    ar = best_arabic(c.get("alternatenames", []))
    name = ar or c["name"]
    if not ar:
        latin += 1
    name = name.replace("\t", " ").replace("\n", " ")
    rows.append((name, round(c["latitude"], 2), round(c["longitude"], 2), c["countrycode"], c["population"]))

# الأكبر سكانًا أولًا لا يهم هنا؛ نرتّب بخط العرض لتسريع أي بحث لاحق
rows.sort(key=lambda r: (r[1], r[2]))
with gzip.open(OUT, "wt", encoding="utf-8", compresslevel=9) as f:
    used = sorted({r[3] for r in rows})
    for cc in used:
        f.write(f"@{cc}\t{country_ar.get(cc, cc)}\n")
    for name, la, lo, cc, _ in rows:
        f.write(f"{name}\t{la}\t{lo}\t{cc}\n")

print(f"{len(rows)} مدينة، منها {len(rows) - latin} بأسماء عربية و{latin} باللاتينية، و{len(used)} دولة -> {OUT}")
