// «الأذكار والمسبحة»: قسم واحد بجزأين منفصلين وواضحين: المسبحة (فعّالة) والأذكار (قادمة).
import 'package:flutter/material.dart';

import 'screen_tasbih.dart';
import 'theme_app.dart';

class DhikrHubScreen extends StatelessWidget {
  const DhikrHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'الأذكار والمسبحة',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _HubCard(
            asset: 'assets/images/a1c.webp',
            title: 'المسبحة',
            subtitle: 'عدّ التسبيح بالضغط أو بأزرار الصوت، مع سجل الأيام والتذكيرات.',
            enabled: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TasbihScreen()),
            ),
          ),
          const SizedBox(height: 16),
          _HubCard(
            icon: Icons.favorite,
            title: 'الأذكار',
            subtitle: 'أذكار الصباح والمساء والنوم وغيرها.',
            enabled: false,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('قريباً إن شاء الله 🚧')),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    this.asset,
    this.icon,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;
  final String? asset;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(30)),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: AppDecor.glass(glow: enabled, radius: 30),
        child: Row(
          children: [
            if (asset != null)
              Image.asset(asset!, width: 72, height: 72, filterQuality: FilterQuality.medium)
            else
              Opacity(
                opacity: enabled ? 1 : 0.55,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: ShapeDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.tealRim, AppColors.bgMid],
                    ),
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(color: AppColors.tealGlow.withValues(alpha: 0.6), width: 1.3),
                    ),
                  ),
                  child: Icon(icon, size: 38, color: AppColors.gold),
                ),
              ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: enabled ? AppColors.textLight : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    enabled ? subtitle : '$subtitle (قريبًا)',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
