#!/usr/bin/env python3
"""يبني assets/data/adhkar.json: أذكار الصباح والمساء والنوم (حصن المسلم) بالتشكيل، مع الأعداد والفضل والمصدر.

لا يُعتمد ذكر إلا إذا طابق نصُّه (بعد تجريد التشكيل والتطويل) نصَّ مصدر مستقل آخر؛ وما لا يؤكده مصدر ثانٍ
يُستبعد ويُطبع في التقرير ليراجعه المطوّر ويقرر إضافته يدويًا.

المصادر (مفتوحة على GitHub):
  osamayy/azkar-db       — الأساس: قوائم الصباح والمساء والنوم منفصلة، مع الفضل والمراجع
  rn0x/Adhkar-json       — حصن المسلم (للتحقق من النص وأعداد النوم)
  Seen-Arabic/Morning-And-Evening-Adhkar-DB — للتحقق من النص والأعداد

تشغيل:  python3 tools/build_adhkar.py assets/data/adhkar.json   (يحتاج إنترنت مرة واحدة)
بعدها: python3 tools/verify_quran.py --update   (لتسجيل بصمة الملف الجديد)
"""
import difflib
import json
import re
import sys
import urllib.request

OUT = sys.argv[1] if len(sys.argv) > 1 else "adhkar.json"
RAW = "https://raw.githubusercontent.com/"
SRC = {
    "osamayy": RAW + "osamayy/azkar-db/master/azkar.json",
    "rn0x": RAW + "rn0x/Adhkar-json/main/adhkar.json",
    "seen": RAW + "Seen-Arabic/Morning-And-Evening-Adhkar-DB/main/ar.json",
}
CATS = [("morning", "أذكار الصباح"), ("evening", "أذكار المساء"), ("sleep", "أذكار النوم")]


def fetch(name):
    with urllib.request.urlopen(SRC[name], timeout=60) as r:
        return json.loads(r.read().decode("utf-8"))


def norm(t):
    t = re.sub(r"[\u064B-\u065F\u0670\u0640\u06D6-\u06ED]", "", t)
    for a, b in [("ٱ", "ا"), ("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ى", "ي"), ("ة", "ه"), ("ؤ", "و"), ("ئ", "ي"), ("ﷲ", "الله")]:
        t = t.replace(a, b)
    t = t.replace("ﷺ", " ").replace("صلى الله عليه وسلم", " ").replace("﴿", " ").replace("﴾", " ")
    t = re.sub(r"[^\u0621-\u064A ]", " ", t)
    return re.sub(r"\s+", " ", t).strip()


def clean(t):
    t = t.replace("\u0640", "")               # التطويل
    t = t.replace("((", "").replace("))", "")  # علامات اقتباس حصن المسلم
    t = re.sub(r"\s+([،,.؛:])", r"\1", t)      # لا مسافة قبل علامات الترقيم
    t = re.sub(r"\s+([\u064B-\u0652])", r"\1", t)   # ولا قبل علامات التشكيل
    t = re.sub(r"[ \t]+", " ", t)
    t = re.sub(r" ?\n ?", "\n", t).strip()
    return t


# إصلاحات نصية محددة اكتُشفت بالمقارنة بين المصادر
FIXES = [
    ("أَعوذُبِكَ", "أَعُوذُ بِكَ"),                  # كلمتان ملتصقتان في المصدر
    (" وَبَارِكْ عَلى", " عَلى"),                    # «وبارك» زيادة ليست في المصدرين الآخرين
    (" وَبَارِكْ على", " على"),
]


# المصدران الآخران يجعلانه مرة واحدة (حديث الحاكم لا يذكر عددًا)، والأساس يجعله ثلاثًا
COUNT_OVERRIDES = {"يا حي يا قيوم": 1}


def fix(t):
    for a, b in FIXES:
        t = t.replace(a, b)
    return t


def main():
    osa = fetch("osamayy")["rows"]
    rn = fetch("rn0x")
    seen = fetch("seen")
    refs = []  # (المصدر، النص المجرّد، العدد)
    for c in rn:
        if c["category"] in ("أذكار الصباح والمساء", "أذكار النوم"):
            for x in c["array"]:
                refs.append(("rn0x", norm(x["text"]), x.get("count")))
    for x in seen:
        refs.append(("seen", norm(x["content"]), x.get("count")))

    out = {"v": 1, "cats": []}
    excluded = []
    count_notes = []
    for cid, title in CATS:
        items = []
        for r in [r for r in osa if r[0] == title]:
            raw, fadl, cnt, ref = r[1], r[2], r[3], r[4]
            n = norm(fix(clean(raw)))
            best = (0.0, None, None)
            for src, t, c in refs:
                if n in t or t in n:
                    score = 1.0
                else:
                    score = difflib.SequenceMatcher(None, n, t, autojunk=False).ratio()
                if score > best[0]:
                    best = (score, src, c)
            if best[0] < 0.9:
                excluded.append((title, n[:70]))
                continue
            count = cnt if isinstance(cnt, int) and cnt >= 1 else None
            other = best[2] if isinstance(best[2], int) and best[2] >= 1 else None
            if count is None:
                count = other or 1
            elif other and other != count:
                count_notes.append((title, n[:50], count, other))
            for key, val in COUNT_OVERRIDES.items():
                if n.startswith(key):
                    count = val
            items.append({"t": fix(clean(raw)), "n": count, "d": clean(fadl or ""), "r": clean(ref or "")})
        out["cats"].append({"id": cid, "title": title, "items": items})

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    for c in out["cats"]:
        print(f"{c['title']}: {len(c['items'])} ذكرًا")
    print(f"\nاستُبعد لعدم تأكيد مصدر ثانٍ لنصه ({len(excluded)}):")
    for e in excluded:
        print("  -", e[0], "|", e[1])
    if count_notes:
        print("\nاختلاف العدد بين المصادر (اعتُمد عدد المصدر الأساس):")
        for c in count_notes:
            print("  -", c)


if __name__ == "__main__":
    main()
