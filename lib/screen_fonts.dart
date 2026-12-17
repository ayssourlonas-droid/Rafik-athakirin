// اختيار خط التطبيق: معاينة لكل خط، ويُطبَّق فورًا على واجهة التطبيق كلها (خط المصحف لا يتغير).
import 'package:flutter/material.dart';

import 'data_fonts.dart';
import 'data_settings.dart';
import 'theme_app.dart';

class FontPickerScreen extends StatelessWidget {
  const FontPickerScreen({super.key});

  static const String _sample = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  static const String _sample2 = 'مواقيت الصلاة ١٢٣٤٥ — 12345';

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'خط التطبيق',
      body: ListenableBuilder(
        listenable: AppSettings.i,
        builder: (context, _) {
          final s = AppSettings.i;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  'يُطبَّق الخط المختار فورًا على واجهة التطبيق كلها. خط المصحف الكريم لا يتغير.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.6),
                ),
              ),
              for (final f in UiFonts.all) _tile(f, s.uiFont == f.id, () => s.setUiFont(f.id)),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(UiFont f, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppDecor.glass(
            borderColor: selected ? AppColors.gold : null,
            borderWidth: selected ? 1.8 : 1,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.label,
                      style: TextStyle(
                        fontFamily: f.family,
                        color: AppColors.gold,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _sample,
                      style: TextStyle(
                          fontFamily: f.family, color: AppColors.textLight, fontSize: 17, height: 1.8),
                    ),
                    Text(
                      _sample2,
                      style: TextStyle(
                          fontFamily: f.family, color: AppColors.textMuted, fontSize: 14, height: 1.6),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: selected ? AppColors.gold : AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
