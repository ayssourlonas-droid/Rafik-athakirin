#!/usr/bin/env python3
"""يبني assets/data/quran_warsh.json.gz (نص ورش عن نافع) ويجلب خطه الرسمي إلى assets/fonts.

المصدر: نص «UthmanicWarsh1 Ver08» الرسمي لمجمع الملك فهد لطباعة المصحف الشريف، كما يحفظه مستودع
fawazahmed0/quran-api (database/originals) مع خطه الأصلي غير المعدَّل «KFGQPC WARSH Uthmanic Script».
الملف الأصلي مقسَّم إلى ٦٢٣٦ سطرًا بحدود آيات حفص نفسها (سطر لكل آية)، وإن كانت الأرقام في أوائل أسطره بترقيم
ورش (فبعض الأسطر بلا رقم حيث تُضمّ آيتان عند ورش). فنعتمد ترتيب الأسطر وحدود السور، فيبقى التفسير والعلامات
والصفحات متسقة، ويُعرض في التطبيق ترقيم حفص حتى في ورش.

فحوص البناء (يفشل إن أخفق أحدها):
 ١) ٦٢٣٦ سطرًا بالضبط، وكل سورة (بحسب عدد آيات حفص) يبدأ سطرها الأول بالرقم ١ في الملف.
 ٢) كل آية تطابق (بعد التوحيد القياسي للترميز) النسخة المعالَجة المستقلة ara-quranwarsh من المستودع نفسه.
 ٣) كل حرف مستعمل له رسم في الخط (fonttools).
نحذف فقط عنوان السورة «سُورَةُ اُ۬لتَّوْبَةِ» الملتصق بأول آية التوبة في الملف، ونُسوّي المسافات، ولا نغيّر كلمات.

تشغيل من جذر المستودع:  python3 tools/build_warsh.py
بعده:  python3 tools/verify_quran.py --update
الترخيص: النص والخط لمجمع الملك فهد (استعمال ونسخ وتوزيع مجاني دون تعديل أو بيع)، والإسناد مذكور في README_ar.md.
"""
import gzip
import json
import pathlib
import re
import sys
import unicodedata
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = "https://raw.githubusercontent.com/fawazahmed0/quran-api/1/"
SRC_TEXT = BASE + "database/originals/" + urllib.parse.quote("UthmanicWarsh1 Ver08.txt")
SRC_ALIGNED = BASE + "editions/ara-quranwarsh.json"
SRC_FONT = BASE + "fonts/uthmanic-warsh1-ver08-org.ttf"
OUT_DATA = ROOT / "assets/data/quran_warsh.json.gz"
OUT_FONT = ROOT / "assets/fonts/UthmanicWarsh_v08.ttf"

# المصدر المعالَج يستبدل بعض علامات التنوين بالرموز U+08F0..2؛ نعكسها لنقارن بالترميز الأصلي
REV = {"\u08f2": "\u0656", "\u08f0": "\u0657", "\u08f1": "\u065e"}


def fetch(url):
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def canon(t):
    t = "".join(REV.get(c, c) for c in t.replace("\u200f", ""))
    return re.sub(r"\s+", "", unicodedata.normalize("NFC", t))


def normalize_start(t):
    w = re.sub(r"[\u064B-\u065F\u0670\u0640\u06D6-\u06ED]", "", t.split(" ")[0])
    return w.replace("ة", "ه").replace("أ", "ا").replace("إ", "ا")


def main():
    index = json.loads((ROOT / "assets/data/surah_index.json").read_text(encoding="utf-8"))
    counts = [s["ayahs"] for s in index]
    assert len(counts) == 114 and sum(counts) == 6236

    raw = fetch(SRC_TEXT).decode("utf-8-sig").split("\n")
    arabic = re.compile(r"[\u0621-\u064A]")
    rows = [l.replace("\u200f", "") for l in raw if arabic.search(l)]
    assert len(rows) == 6236, f"عدد أسطر الآيات {len(rows)} بدل 6236"

    nums, texts = [], []
    for l in rows:
        m = re.match(r"^\s*(\d+)\s*(.*)$", l)
        # الرقم قد يغيب حيث يضم ورش آيتين في آية واحدة (والسطر يبقى بحدود حفص)
        nums.append(int(m.group(1)) if m else None)
        t = re.sub(r"\s+", " ", m.group(2) if m else l).strip()
        texts.append(t)

    # عنوان السورة الملتصق بأول آية في التوبة
    i9 = sum(counts[:8])
    # (يُحذف بكلمتيه الأوليتين؛ ونتأكد أنه الوحيد في الملف وأن التالي هو «براءة»)
    assert re.match(r"^سُورَةُ\s+\S+\s+", texts[i9]), "لم أجد عنوان التوبة المتوقع في أول آيتها"
    assert sum(bool(re.match(r"^سُورَةُ\s", t)) for t in texts) == 1, "عناوين سور أخرى ملتصقة بالآيات"
    texts[i9] = re.sub(r"^سُورَةُ\s+\S+\s+", "", texts[i9]).strip()
    assert normalize_start(texts[i9]) == "براءه", "أول كلمة بعد حذف العنوان ليست «براءة»"

    # ١) حدود السور: أول سطر في كل سورة يحمل الرقم ١
    surahs, pos = [], 0
    for si, n in enumerate(counts):
        assert nums[pos] == 1, f"سورة {si + 1}: أول سطر فيها ليس الرقم ١ (حدود السور لا تطابق عدد آيات حفص)"
        surahs.append(texts[pos:pos + n])
        pos += n
    assert pos == 6236

    # ٢) مطابقة المصدر المعالَج المستقل
    aligned = json.loads(fetch(SRC_ALIGNED).decode("utf-8"))["quran"]
    assert len(aligned) == 6236
    bad = [(v["chapter"], v["verse"]) for v, t in zip(aligned, texts) if canon(v["text"]) != canon(t)]
    assert not bad, f"آيات لا تطابق المصدر المعالَج: {bad[:10]}"

    # ٣) الخط
    OUT_FONT.parent.mkdir(parents=True, exist_ok=True)
    if not OUT_FONT.exists():
        OUT_FONT.write_bytes(fetch(SRC_FONT))
    try:
        from fontTools.ttLib import TTFont
        cmap = TTFont(OUT_FONT).getBestCmap()
        used = {c for s in surahs for a in s for c in a if not c.isspace()}
        missing = sorted(hex(ord(c)) for c in used if ord(c) not in cmap)
        assert not missing, f"حروف بلا رسم في الخط: {missing}"
    except ImportError:
        print("تنبيه: لم يُفحص الخط (pip install fonttools)")

    payload = json.dumps({"v": 1, "riwaya": "warsh", "surahs": surahs}, ensure_ascii=False, separators=(",", ":"))
    with open(OUT_DATA, "wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, mtime=0, compresslevel=9) as gz:
            gz.write(payload.encode("utf-8"))
    print(f"{len(surahs)} سورة، {sum(map(len, surahs))} آية -> {OUT_DATA.name} ({OUT_DATA.stat().st_size} بايت)")
    print(f"الخط -> {OUT_FONT.name} ({OUT_FONT.stat().st_size} بايت)")


if __name__ == "__main__":
    sys.exit(main())
