#!/usr/bin/env python3
"""يبني assets/data/sira.json.gz: «السيرة النبوية» لابن هشام (ت ٢١٣ هـ) مقسّمة إلى أبواب وفقرات وأبيات.

المصدر: مدونة OpenITI المفتوحة، نسخة «Shamela0023833» (طبعة مصطفى السقا وإبراهيم الأبياري وعبد الحفيظ شلبي)،
وهي نسخة نُظّفت من الحواشي والمقدمات (CLEANED_VERSION). نزيل منها علامات الصفحات (PageV..) وعلامات
الأسطر (ms..) وأرقام الحواشي المتبقية ([..])، ولا نغيّر في كلمات النص.

التنسيق (قوائم نصوص بسابقة نوع): "h:" عنوان فرعي، "p:" فقرة، "v:" بيت شعر (شطران بينهما TAB).

تشغيل:  python3 tools/build_sira.py assets/data/sira.json.gz   (يحتاج إنترنت مرة واحدة)
بعدها: python3 tools/verify_quran.py --update   (لتسجيل بصمة الملف)
الترخيص: إصدارات OpenITI على Zenodo بترخيص CC BY-NC-SA 4.0 (إسناد + غير تجاري + المشاركة بالمثل للنص المعدَّل)؛ انظر THIRD_PARTY_NOTICES.md وREADME_ar.md.
"""
import gzip
import json
import re
import sys
import urllib.request

OUT = sys.argv[1] if len(sys.argv) > 1 else "sira.json.gz"
URL = ("https://raw.githubusercontent.com/OpenITI/0225AH/master/data/0213IbnHisham/"
       "0213IbnHisham.SiraNabawiyya/0213IbnHisham.SiraNabawiyya.Shamela0023833-ara1.completed")

# أطوار السيرة: (العنوان، رقم أول باب، رقم آخر باب) بحسب ترتيب الأبواب في الكتاب
ERAS = [
    ("نسبه وأخبار العرب قبل مولده", 0, 39),
    ("مولده ونشأته قبل البعثة", 40, 54),
    ("البعثة والدعوة في مكة", 55, 108),
    ("الهجرة واستقراره في المدينة", 109, 127),
    ("أول المغازي وغزوة بدر", 128, 159),
    ("من أحد إلى الخندق", 160, 177),
    ("من بني المصطلق إلى الحديبية وخيبر ومؤتة", 178, 194),
    ("فتح مكة وحنين والطائف", 195, 203),
    ("تبوك وعام الوفود", 204, 230),
    ("حجة الوداع وبقية السرايا", 231, 257),
    ("مرضه ووفاته صلى الله عليه وسلم", 258, 263),
]

MARK = re.compile(r"PageV\d+P\d+|\bms\d+\b|\[\d+\]")


def clean(s):
    s = MARK.sub(" ", s)
    s = re.sub(r"\s+", " ", s).strip()
    return s


def main():
    with urllib.request.urlopen(URL, timeout=120) as r:
        raw = r.read().decode("utf-8")
    lines = raw.split("\n")
    start = next(i for i, l in enumerate(lines) if "#META#Header#End#" in l) + 1

    chapters = []
    cur = None
    para = None  # الفقرة الجارية

    def flush():
        nonlocal para
        if cur is not None and para is not None:
            t = clean(para)
            if t:
                if " ... " in t and t.count(" ... ") == 1 and len(t) < 150 and not t.endswith(":"):
                    a, b = t.split(" ... ")
                    cur["b"].append("v:" + a.strip() + "\t" + b.strip())
                else:
                    cur["b"].append("p:" + t)
        para = None

    for l in lines[start:]:
        if l.startswith("### | "):
            flush()
            cur = {"t": clean(l[6:]).rstrip("."), "b": []}
            chapters.append(cur)
        elif l.startswith("### || "):
            flush()
            if cur is not None:
                cur["b"].append("h:" + clean(l[7:]))
        elif l.startswith("### "):
            flush()
        elif l.startswith("# "):
            flush()
            para = l[2:]
        elif l.startswith("~~"):
            if para is None:
                para = l[2:]
            else:
                para += " " + l[2:]
        elif l.strip() and not l.startswith("#"):
            flush()
            para = l
    flush()

    assert len(chapters) == 264, len(chapters)
    assert ERAS[-1][2] == len(chapters) - 1
    out = {"v": 1, "eras": [{"t": t, "a": a, "z": z} for t, a, z in ERAS], "ch": chapters}
    with gzip.open(OUT, "wt", encoding="utf-8", compresslevel=9) as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))

    blocks = sum(len(c["b"]) for c in chapters)
    verses = sum(1 for c in chapters for b in c["b"] if b.startswith("v:"))
    print(f"{len(chapters)} بابًا، {blocks} مقطعًا ({verses} بيتًا) -> {OUT}")


if __name__ == "__main__":
    main()
