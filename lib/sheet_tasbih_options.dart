// خيارات المسبحة: صوت المسبحة والاهتزاز، ثم العدّ بأزرار الصوت، الشاشة المطفأة، نطق الذكر، إبقاء الشاشة مضاءة.
import 'package:flutter/material.dart';

import 'data_tasbih.dart';
import 'service_keys.dart';
import 'theme_app.dart';

void showTasbihOptions(BuildContext context, {required VoidCallback onChanged}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bgMid,
    builder: (_) => _OptionsSheet(onChanged: onChanged),
  );
}

class _OptionsSheet extends StatelessWidget {
  const _OptionsSheet({required this.onChanged});

  final VoidCallback onChanged;

  Future<void> _checkSpeech(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await VolumeKeys.ttsStatus(); // يهيّئ محرك النطق
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final st = await VolumeKeys.ttsStatus();
    if (st == 'missing') {
      messenger.showSnackBar(const SnackBar(
        content: Text('لا يتوفر صوت عربي للنطق في هاتفك. ثبّت «خدمات Google للكلام» وحمّل اللغة العربية.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tasbih.i;
    return SafeArea(
      child: ListenableBuilder(
        listenable: t,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('الصوت والاهتزاز والشاشة',
                  style: TextStyle(color: AppColors.gold, fontSize: 18)),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.gold,
                secondary: AppIcons.sound(on: t.sound, size: 36),
                title: const Text('صوت المسبحة', style: TextStyle(color: AppColors.textLight)),
                subtitle: const Text(
                  'نقرة عند كل تسبيحة ونغمة عند اكتمال العدد.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                value: t.sound,
                onChanged: (_) => t.toggleSound(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.gold,
                secondary: AppIcons.dimmed(AppIcons.vibrate(size: 36), dim: !t.vibrate),
                title: const Text('الاهتزاز', style: TextStyle(color: AppColors.textLight)),
                subtitle: const Text(
                  'اهتزاز خفيف عند كل تسبيحة.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                value: t.vibrate,
                onChanged: (_) => t.toggleVibrate(),
              ),
              const Divider(color: AppColors.cardBorder, height: 20),
              const Text('أزرار الصوت في الهاتف',
                  style: TextStyle(color: AppColors.goldSoft, fontSize: 15)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.gold,
                title: const Text('العدّ بأزرار الصوت', style: TextStyle(color: AppColors.textLight)),
                subtitle: const Text(
                  'رفع الصوت أو خفضه يحسب تسبيحة والمسبحة مفتوحة. ضغطتان سريعتان (أقل من ثلث ثانية) تتراجعان عن آخر تسبيحة.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                value: t.volumeKeys,
                onChanged: (v) {
                  t.setVolumeKeys(v);
                  onChanged();
                },
              ),
              if (t.volumeKeys) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.gold,
                  title: const Text('العدّ والشاشة مطفأة (تجريبي)',
                      style: TextStyle(color: AppColors.textLight)),
                  subtitle: const Text(
                    'يُبقي إشعارًا دائمًا ويعمل بحسب الهاتف. ما دام مفعّلًا لا تغيّر الأزرار مستوى الصوت، '
                    'فاتركه مطفأً إن لم تحتجه.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  value: t.keysScreenOff,
                  onChanged: (v) {
                    t.setKeysScreenOff(v);
                    onChanged();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.gold,
                  title: const Text('نطق الذكر بصوت مسموع', style: TextStyle(color: AppColors.textLight)),
                  subtitle: const Text(
                    'ينطق الذكر (مثل «سبحان الله») عند كل ضغطة بالأزرار، ليعرف من لا ينظر إلى الشاشة أن العدّ تم.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  value: t.keysSpeak,
                  onChanged: (v) {
                    t.setKeysSpeak(v);
                    if (v) _checkSpeech(context);
                  },
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.gold,
                title: const Text('إبقاء الشاشة مضاءة أثناء المسبحة',
                    style: TextStyle(color: AppColors.textLight)),
                value: t.keepAwake,
                onChanged: (v) {
                  t.setKeepAwake(v);
                  onChanged();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
