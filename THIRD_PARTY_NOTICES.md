# إشعارات المواد الخارجية / Third-party notices

## السيرة النبوية لابن هشام — `assets/data/sira.json.gz`

- **المصدر:** مدونة OpenITI، النسخة `0213IbnHisham.SiraNabawiyya.Shamela0023833-ara1.completed` (طبعة مصطفى السقا وإبراهيم الأبياري وعبد الحفيظ شلبي، شركة مكتبة ومطبعة مصطفى البابي الحلبي، ط٢، ١٣٧٥هـ/١٩٥٥م)، المأخوذة من المكتبة الشاملة.
- **المرجع:** Nigst, Romanov, Savant, Seydi, Verkinderen. *OpenITI: a Machine-Readable Corpus of Islamicate Texts*. Zenodo. https://doi.org/10.5281/zenodo.3082463
- **الترخيص:** Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0): https://creativecommons.org/licenses/by-nc-sa/4.0/
- **التعديلات التي أُجريت (`tools/build_sira.py`):** إزالة علامات الصفحات (`PageV..`) وعلامات الأسطر (`ms..`) وأرقام الحواشي المتبقية، وتقسيم النص إلى أبواب وفقرات وأبيات؛ دون تغيير كلمات النص.
- **الشروط:** الإسناد (مذكور في شاشة «عن التطبيق»)، والاستعمال غير التجاري، ومشاركة النص المعدَّل بالترخيص نفسه.

English: the processed text `assets/data/sira.json.gz` is derived from the OpenITI corpus (CC BY-NC-SA 4.0) and is shared under the same license. Changes: page/line markers and footnote numbers removed; text split into chapters, paragraphs and verses; no wording changed.

## شخصيات دليل الوضوء والصلاة — `assets/models/*.bin`

- **المصدر:** Quaternius، حزمة Universal Base Characters (النسخة Standard): `Superhero_Male_FullBody` و`Superhero_Female_FullBody`. https://quaternius.com/packs/universalbasecharacters.html
- **الترخيص:** CC0 1.0 (التخصيص للملك العام)؛ لا يُشترط الإسناد وقد أبقيناه في «عن التطبيق» تقديرًا.
- **التعديلات (`tools/build_characters`):** تخفيف المثلثات من نحو 12.5 ألفًا إلى نحو 4.5 ألف للجسم، وخبز لون النسيج في ألوان رؤوس، وتوحيد لون الوجه (بلا ملامح)، وحذف الشعر والحاجبين والعينين، وإضافة طبقات الملابس (قميص وبنطال، ثوب وطاقية، فستان وخمار) تتبع الهيكل العظمي نفسه.

## خطوط الواجهة — `assets/ui_fonts/`

الأميري، شهرزاد الجديد، تجوال، المراعي، عارف رقعة: SIL Open Font License 1.1. نصوص التراخيص في `assets/ui_fonts/licenses/`.

## مواد أخرى

مجمع الملك فهد (نص المصحف والخط والتفسير الميسر)، الدرر السنية (الأسماء الحسنى)، IslamHouse (الأربعون النووية)، حصن المسلم (مشاريع osamayy/azkar-db وrn0x/Adhkar-json وSeen-Arabic)، GeoNames (CC BY 4.0): الإسناد في شاشة «عن التطبيق».
