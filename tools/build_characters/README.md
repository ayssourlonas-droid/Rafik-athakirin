# سكربتات الشخصيات (رجل/امرأة)

تُنتج `assets/models/{man,woman}_{wudu,prayer}.bin` من حزمة Quaternius «Universal Base Characters» (CC0، النسخة Standard).

```
pip install numpy scipy pillow fast-simplification matplotlib
export CHAR_PACK="/مسار/Universal Base Characters[Standard]/Base Characters/Godot - UE/"
python prep.py     # تخفيف المثلثات وخبز ألوان النسيج ونقل أوزان الهيكل  -> work/*.npz
python export.py   # بناء الملابس وتصدير أربعة ملفات                      -> out/*.bin
```

- `build.py`: الملابس طبقات تتبع الهيكل نفسه (نسخة من سطح الجسم مدفوعة قليلًا، أو حلقات ملتفّة)، وسدّ الثقوب الصغيرة.
- `poses2.py`: الوضعيات (راديان، محاور العالم بعد حركة الأب)، وبقيتها نسخ إلى `lib/screen_guide.dart`.
- `sim3.py`: محاكٍ بلغة Python (matplotlib) لمعاينة الوضعيات قبل نقلها إلى Dart.
- الصيغة `CHR1` موصوفة في رأس `lib/service_char.dart`.
