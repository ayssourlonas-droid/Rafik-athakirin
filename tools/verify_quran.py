#!/usr/bin/env python3
"""يتحقق من سلامة نص القرآن في المشروع، ويُشغَّل تلقائيًا قبل كل بناء (build_apk.yml).

الفحوص:
 1) بصمة SHA-256 لكل ملف في assets/data وassets/fonts مطابقة لـ tools/quran_checksums.txt
    (أي تغيير ولو حرف واحد في بيانات القرآن أو تفسيره أو خطه يفشل البناء).
 2) البنية: 114 سورة و6236 آية، وعدد آيات كل سورة يطابق surah_index.json.
 3) البسملة: نص المجمع لا يضعها داخل الآية الأولى (تُعرض عنوانًا مستقلًا). نتحقق أن آية الفاتحة الأولى
    هي البسملة بشكلها المرجعي، وأن أي سورة أخرى لا تبدأ آيتها الأولى بكلماتها.
 4) الخط: كل حرف في نص القرآن له رسم حقيقي في الخط (ليس مفقودًا ولا بديلًا أسود/دائرة منقّطة).
    يحتاج fonttools: pip install fonttools. ترميز نص المجمع خاص بخطه، فلا يُبدَّل الخط إلا مع نصه.
 5) رواية ورش (assets/data/quran_warsh.json.gz): ١١٤ سورة وعدد آيات كل سورة يطابق الفهرس، والبسملة الورشية
    في الفاتحة وليست داخل الآية الأولى لغيرها، وكل حرف له رسم في خط ورش الرسمي (UthmanicWarsh*.ttf).

بعد تعديل مقصود في البيانات (استبدال ملف مثلًا): python3 tools/verify_quran.py --update
"""
import gzip
import hashlib
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SUMS = ROOT / "tools/quran_checksums.txt"
GUARDED = ["assets/data", "assets/fonts"]

# البسملة بترميز المجمع (الفاتحة آية 1): السكون U+06E1 وبعدها الألف الخنجرية U+0670
BASMALA = "\u0628\u0650\u0633\u06e1\u0645\u0650 \u0671\u0644\u0644\u0651\u064e\u0647\u0650 \u0671\u0644\u0631\u0651\u064e\u062d\u06e1\u0645\u064e\u0670\u0646\u0650 \u0671\u0644\u0631\u0651\u064e\u062d\u0650\u064a\u0645\u0650"

MARKS = re.compile("[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
SUBS = [("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ٱ", "ا"), ("ى", "ي"), ("ة", "ه"), ("ؤ", "و"), ("ئ", "ي"), ("ء", "")]
TARGET = ["بسم", "الله", "الرحمن", "الرحيم"]


def normalize(t):  # نفس normalizeArabic في lib/data_repo.dart
    s = MARKS.sub("", t)
    for a, b in SUBS:
        s = s.replace(a, b)
    return s.lower()


def file_hashes():
    out = {}
    for sub in GUARDED:
        for p in sorted((ROOT / sub).rglob("*")):
            if p.is_file():
                out[p.relative_to(ROOT).as_posix()] = hashlib.sha256(p.read_bytes()).hexdigest()
    return out


def check_font(data, pattern="UthmanicHafs*.ttf"):
    """كل حرف مستعمل في نص القرآن له رسم حقيقي في الخط (لا غياب ولا رسم بديل).

    الرسم البديل في خطوط المجمع دائرة منقّطة بقرص أسود بعرض كامل (نحو 1442 وحدة) تظهر مكان أي علامة
    لا رسم لها في ترميز النص. العلامات الحقيقية (تشكيل ووقف) ضيقة العرض، فنعدّ أي علامة عرضها فوق
    الحد بديلًا. وتُستثنى الرموز المستقلة العريضة بطبيعتها: ۝ (U+06DD) و۞ (U+06DE) و۩ (U+06E9).
    """
    try:
        from fontTools.ttLib import TTFont
    except ImportError:
        return ["فحص الخط يحتاج fonttools: pip install fonttools"]
    fonts = sorted((ROOT / "assets/fonts").glob(pattern))
    if len(fonts) != 1:
        return [f"المتوقع خط قرآني واحد في assets/fonts لا {len(fonts)}"]
    f = TTFont(fonts[0])
    cmap, hmtx = f.getBestCmap(), f["hmtx"]
    standalone = {0x06DD, 0x06DE, 0x06E9}
    max_mark_advance = 900
    chars = sorted({c for s in data for a in s["ayahs"] for c in a})
    errs = []
    for c in chars:
        cp = ord(c)
        g = cmap.get(cp)
        if g is None:
            errs.append(f"الحرف U+{cp:04X} غير موجود في الخط")
            continue
        is_mark = (0x0610 <= cp <= 0x061A or 0x064B <= cp <= 0x065F or cp == 0x0670
                   or 0x06D6 <= cp <= 0x06ED) and cp not in standalone
        if is_mark and hmtx[g][0] > max_mark_advance:
            errs.append(f"العلامة U+{cp:04X} تُرسم في الخط دائرة بديلة بعرض {hmtx[g][0]} (الخط لا يناسب هذا الترميز)")
    if not errs:
        print(f"الخط {fonts[0].name}: {len(chars)} حرفًا مستعملًا كلها لها رسم حقيقي")
    return errs


def main():
    current = file_hashes()
    if "--update" in sys.argv:
        SUMS.write_text("".join(f"{h}  {p}\n" for p, h in sorted(current.items())), encoding="utf-8")
        print(f"حُدّث {SUMS.name}: {len(current)} ملفًا")
        return 0

    errors, notes = [], []

    # 1) البصمات
    expected = {}
    for line in SUMS.read_text(encoding="utf-8").splitlines():
        if line.strip():
            h, p = line.split("  ", 1)
            expected[p] = h
    for p in sorted(set(expected) | set(current)):
        if p not in current:
            errors.append(f"ملف مفقود: {p}")
        elif p not in expected:
            errors.append(f"ملف جديد غير مسجَّل: {p}")
        elif current[p] != expected[p]:
            errors.append(f"تغيّر محتوى الملف: {p}")

    # 2) البنية
    data = json.loads((ROOT / "assets/data/quran_uthmani.json").read_text(encoding="utf-8"))["surahs"]
    index = json.loads((ROOT / "assets/data/surah_index.json").read_text(encoding="utf-8"))
    if len(data) != 114:
        errors.append(f"عدد السور {len(data)} بدل 114")
    total = sum(len(s["ayahs"]) for s in data)
    if total != 6236:
        errors.append(f"عدد الآيات {total} بدل 6236")
    for i, s in enumerate(data):
        if i < len(index) and len(s["ayahs"]) != index[i]["ayahs"]:
            errors.append(f"سورة {i + 1}: عدد الآيات {len(s['ayahs'])} لا يطابق الفهرس {index[i]['ayahs']}")

    # 3) البسملة
    if data and data[0]["ayahs"][0] != BASMALA:
        errors.append("الفاتحة آية 1 ليست البسملة بشكلها المرجعي")
    for i, s in enumerate(data):
        n = i + 1
        words = s["ayahs"][0].split(" ")
        has = len(words) > 4 and [normalize(w) for w in words[:4]] == TARGET
        if n not in (1, 9) and has:
            errors.append(f"سورة {n}: الآية الأولى تبدأ ببسملة داخل النص (المتوقع نص المجمع بلا بسملة)")
        if n == 9 and has:
            errors.append("سورة 9: لا بسملة في التوبة")

    # 4) الخط
    errors += check_font(data)

    # 5) رواية ورش
    wpath = ROOT / "assets/data/quran_warsh.json.gz"
    if not wpath.exists():
        errors.append("ملف رواية ورش مفقود: assets/data/quran_warsh.json.gz")
    else:
        wd = json.loads(gzip.decompress(wpath.read_bytes()).decode("utf-8"))["surahs"]
        if len(wd) != 114:
            errors.append(f"ورش: عدد السور {len(wd)} بدل 114")
        for i, s in enumerate(wd):
            if i < len(index) and len(s) != index[i]["ayahs"]:
                errors.append(f"ورش: سورة {i + 1} فيها {len(s)} آية لا {index[i]['ayahs']}")
        if wd and [normalize(w) for w in wd[0][0].split(" ")] != TARGET:
            errors.append("ورش: الفاتحة آية 1 ليست البسملة")
        for i, s in enumerate(wd):
            n = i + 1
            words = s[0].split(" ")
            has = len(words) > 4 and [normalize(w) for w in words[:4]] == TARGET
            if n not in (1, 9) and has:
                errors.append(f"ورش: سورة {n} تبدأ آيتها الأولى ببسملة داخل النص")
            if n == 9 and (has or words[0].startswith("سُورَةُ")):
                errors.append("ورش: سورة 9 فيها بسملة أو عنوان سورة داخل الآية الأولى")
        errors += check_font([{"ayahs": s} for s in wd], "UthmanicWarsh*.ttf")

    for n in notes:
        print("ملاحظة:", n)
    if errors:
        print("✗ فشل التحقق من نص القرآن:")
        for e in errors:
            print("  -", e)
        return 1
    print(f"✓ نص القرآن سليم: {len(current)} ملفًا مطابقًا للبصمات، 114 سورة، {total} آية، ولا بسملة داخل الآيات، وكل حرف له رسم في الخط، ورواية ورش سليمة")
    return 0


if __name__ == "__main__":
    sys.exit(main())
