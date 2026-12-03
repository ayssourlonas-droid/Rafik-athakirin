// أزرار الصوت للمسبحة (رفع/خفض) + نطق الذكر + إبقاء الشاشة مضاءة، عبر قناة أصلية (rafiq/keys).
import 'package:flutter/services.dart' show MethodChannel, MissingPluginException, PlatformException;

class VolumeKeys {
  static const MethodChannel _ch = MethodChannel('rafiq/keys');

  /// تُستدعى عند كل ضغطة على رفع الصوت أو خفضه (والتطبيق مفتوح أو الشاشة مطفأة بالخدمة).
  static void Function()? onPress;
  static bool _handlerSet = false;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'press') onPress?.call();
      return null;
    });
  }

  static Future<void> start({required bool screenOff}) async {
    _ensureHandler();
    try {
      await _ch.invokeMethod<void>('start', {'screenOff': screenOff});
    } on PlatformException {
      // لا شيء
    } on MissingPluginException {
      // لا شيء
    }
  }

  static Future<void> stop() async {
    try {
      await _ch.invokeMethod<void>('stop');
    } on PlatformException {
      // لا شيء
    } on MissingPluginException {
      // لا شيء
    }
  }

  static Future<void> speak(String text) async {
    try {
      await _ch.invokeMethod<String>('speak', {'text': text});
    } on PlatformException {
      // لا شيء
    } on MissingPluginException {
      // لا شيء
    }
  }

  static Future<void> stopSpeak() async {
    try {
      await _ch.invokeMethod<void>('stopSpeak');
    } on PlatformException {
      // لا شيء
    } on MissingPluginException {
      // لا شيء
    }
  }

  /// حالة النطق في الهاتف: ready (جاهز بالعربية) | missing (لا صوت عربي) | pending (يتهيأ).
  static Future<String> ttsStatus() async {
    try {
      return await _ch.invokeMethod<String>('ttsStatus') ?? 'missing';
    } on PlatformException {
      return 'missing';
    } on MissingPluginException {
      return 'missing';
    }
  }

  static Future<void> keepAwake(bool on) async {
    try {
      await _ch.invokeMethod<void>('keepAwake', {'on': on});
    } on PlatformException {
      // لا شيء
    } on MissingPluginException {
      // لا شيء
    }
  }
}
