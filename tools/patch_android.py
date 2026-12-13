#!/usr/bin/env python3
"""يعدّل مجلد android المُولَّد أثناء البناء (لا يُرفع إلى المستودع).

يضيف: الصلاحيات (إشعارات، منبّهات دقيقة، موقع، إقلاع)، مستقبلات الإشعارات المجدولة،
و"core library desugaring" الذي تشترطه حزمة الإشعارات، ويرفع minSdk إلى 24.
يطبع كل تعديل، ويفشل بوضوح إن لم يجد النمط المتوقع بدل أن يُبنى تطبيق ناقص بصمت."""
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("android")
errors = []

# ───────────── AndroidManifest.xml ─────────────
mf = ROOT / "app/src/main/AndroidManifest.xml"
s = mf.read_text(encoding="utf-8")
perms = [
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.USE_FULL_SCREEN_INTENT",  # شاشة الأذان فوق القفل
    "android.permission.POST_PROMOTED_NOTIFICATIONS",  # أندرويد 16: التحديثات الحية (شريحة شريط الحالة / Now Bar)
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
    "android.permission.FOREGROUND_SERVICE",  # عدّ المسبحة بأزرار الصوت والشاشة مطفأة
    "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
    "android.permission.WAKE_LOCK",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_FINE_LOCATION",
]
lines = "".join(f'    <uses-permission android:name="{p}" />\n' for p in perms if p not in s)
if "<application" not in s:
    errors.append("AndroidManifest: لم أجد وسم <application>")
else:
    s = s.replace("<application", lines + "    <application", 1) if lines else s
    receivers = ""
    if "ScheduledNotificationReceiver" not in s:
        receivers += '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />\n'
    if "ScheduledNotificationBootReceiver" not in s:
        receivers += (
            '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
            "            <intent-filter>\n"
            '                <action android:name="android.intent.action.BOOT_COMPLETED" />\n'
            '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />\n'
            '                <action android:name="android.intent.action.QUICKBOOT_POWERON" />\n'
            '                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />\n'
            "            </intent-filter>\n"
            "        </receiver>\n"
        )
    if "LiveCountdownReceiver" not in s:
        receivers += (
            '        <receiver android:exported="false" android:name=".LiveCountdownReceiver">\n'
            "            <intent-filter>\n"
            '                <action android:name="android.intent.action.BOOT_COMPLETED" />\n'
            '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />\n'
            "            </intent-filter>\n"
            "        </receiver>\n"
        )
    if "TasbihKeysService" not in s:
        receivers += '        <service android:name=".TasbihKeysService" android:exported="false" android:foregroundServiceType="mediaPlayback" />\n'
    if receivers:
        if "</application>" not in s:
            errors.append("AndroidManifest: لم أجد </application>")
        else:
            s = s.replace("</application>", receivers + "    </application>", 1)
    mf.write_text(s, encoding="utf-8")
    print("✓ AndroidManifest: صلاحيات + مستقبلات الإشعارات")

# ───────────── build.gradle(.kts) ─────────────
kts = ROOT / "app/build.gradle.kts"
groovy = ROOT / "app/build.gradle"
if kts.exists():
    g = kts.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g, n = re.subn(r"(compileOptions\s*\{)", r"\1\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        if n == 0: errors.append("build.gradle.kts: لم أجد compileOptions")
    if "desugar_jdk_libs" not in g:
        dep = 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        if re.search(r"^dependencies\s*\{", g, re.M):
            g = re.sub(r"^(dependencies\s*\{)", r"\1\n    " + dep, g, count=1, flags=re.M)
        else:
            g += "\ndependencies {\n    " + dep + "\n}\n"
    g, n = re.subn(r"minSdk\s*=\s*[^\n]+", "minSdk = 24", g, count=1)
    if n == 0: errors.append("build.gradle.kts: لم أجد minSdk")
    # توقيع الإصدار: إن وُجد android/key.properties (يكتبه الـ workflow من أسرار GitHub) نوقّع به،
    # وإلا يبقى توقيع التطوير فيعمل البناء بلا أسرار (لكن لا يصلح للنشر)
    if "keystoreProps" not in g:
        load = (
            'val keystoreFile = rootProject.file("key.properties")\n'
            'val keystoreProps = Properties()\n'
            'if (keystoreFile.exists()) {\n'
            '    keystoreProps.load(FileInputStream(keystoreFile))\n'
            '}\n\n'
        )
        sign = (
            '\n    signingConfigs {\n'
            '        create("release") {\n'
            '            if (keystoreFile.exists()) {\n'
            '                keyAlias = keystoreProps["keyAlias"] as String\n'
            '                keyPassword = keystoreProps["keyPassword"] as String\n'
            '                storeFile = file(keystoreProps["storeFile"] as String)\n'
            '                storePassword = keystoreProps["storePassword"] as String\n'
            '            }\n'
            '        }\n'
            '    }\n'
        )
        g, n1 = re.subn(r"^android\s*\{", lambda m: load + m.group(0) + sign, g, count=1, flags=re.M)
        # الاستيراد يجب أن يكون في أعلى الملف قبل أي كتلة (وإلا فـ java.util يُفهم إضافة Gradle لا حزمة)
        g = "import java.io.FileInputStream\nimport java.util.Properties\n\n" + g
        g, n2 = re.subn(
            r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
            lambda m: 'signingConfig = if (keystoreFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
            g, count=1)
        if n1 == 0: errors.append("build.gradle.kts: لم أجد كتلة android {")
        if n2 == 0: errors.append("build.gradle.kts: لم أجد سطر signingConfig للإصدار (تغيّر قالب Flutter؟)")
    kts.write_text(g, encoding="utf-8")
    print("✓ build.gradle.kts: desugaring + minSdk 24 + توقيع الإصدار")
elif groovy.exists():
    g = groovy.read_text(encoding="utf-8")
    if "coreLibraryDesugaringEnabled" not in g:
        g, n = re.subn(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", g, count=1)
        if n == 0: errors.append("build.gradle: لم أجد compileOptions")
    if "desugar_jdk_libs" not in g:
        dep = "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"
        if re.search(r"^dependencies\s*\{", g, re.M):
            g = re.sub(r"^(dependencies\s*\{)", r"\1\n    " + dep, g, count=1, flags=re.M)
        else:
            g += "\ndependencies {\n    " + dep + "\n}\n"
    g, n = re.subn(r"minSdkVersion\s+[^\n]+", "minSdkVersion 24", g, count=1)
    if n == 0: errors.append("build.gradle: لم أجد minSdkVersion")
    if "keystoreProps" not in g:
        load = (
            'def keystoreFile = rootProject.file("key.properties")\n'
            'def keystoreProps = new Properties()\n'
            'if (keystoreFile.exists()) {\n'
            '    keystoreProps.load(new FileInputStream(keystoreFile))\n'
            '}\n\n'
        )
        sign = (
            '\n    signingConfigs {\n'
            '        release {\n'
            '            if (keystoreFile.exists()) {\n'
            "                keyAlias keystoreProps['keyAlias']\n"
            "                keyPassword keystoreProps['keyPassword']\n"
            "                storeFile file(keystoreProps['storeFile'])\n"
            "                storePassword keystoreProps['storePassword']\n"
            '            }\n'
            '        }\n'
            '    }\n'
        )
        g, n1 = re.subn(r"^android\s*\{", lambda m: load + m.group(0) + sign, g, count=1, flags=re.M)
        g, n2 = re.subn(
            r"signingConfig\s+signingConfigs\.debug",
            lambda m: "signingConfig keystoreFile.exists() ? signingConfigs.release : signingConfigs.debug",
            g, count=1)
        if n1 == 0: errors.append("build.gradle: لم أجد كتلة android {")
        if n2 == 0: errors.append("build.gradle: لم أجد سطر signingConfig للإصدار (تغيّر قالب Flutter؟)")
    groovy.write_text(g, encoding="utf-8")
    print("✓ build.gradle: desugaring + minSdk 24 + توقيع الإصدار")
else:
    errors.append("لم أجد app/build.gradle(.kts)")

# ───────────── معاينة الأذان من res/raw (نسخة واحدة من ملفات الصوت) ─────────────
KOTLIN = """package __PKG__

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.view.KeyEvent
import android.view.Surface
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null
    private var pool: SoundPool? = null
    private val sfxIds = HashMap<String, Int>()
    private val sfxReady: MutableSet<Int> = java.util.concurrent.ConcurrentHashMap.newKeySet()

    private fun ensurePool(): SoundPool {
        pool?.let { return it }
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val sp = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(attrs).build()
        sp.setOnLoadCompleteListener { _, sampleId, status ->
            if (status == 0) sfxReady.add(sampleId)
        }
        pool = sp
        return sp
    }

    private var lockMode = false

    // أزرار الصوت للمسبحة + النطق
    private var keysEnabled = false
    private var keysChannel: MethodChannel? = null
    private var tts: TextToSpeech? = null
    private var ttsState = "pending" // pending | ready | missing

    private fun ensureTts() {
        if (tts != null) return
        tts = TextToSpeech(applicationContext) { status ->
            ttsState = if (status == TextToSpeech.SUCCESS) {
                val r = tts?.setLanguage(Locale("ar"))
                if (r == null || r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) "missing" else "ready"
            } else {
                "missing"
            }
        }
    }

    // نعترض رفع/خفض الصوت قبل أي عرض ما دامت المسبحة مفتوحة، فلا يتغير مستوى الصوت
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val k = event.keyCode
        if (keysEnabled && (k == KeyEvent.KEYCODE_VOLUME_UP || k == KeyEvent.KEYCODE_VOLUME_DOWN)) {
            if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                keysChannel?.invokeMethod("press", null)
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    private fun setKeys(on: Boolean, screenOff: Boolean) {
        keysEnabled = on
        val svc = Intent(this, TasbihKeysService::class.java)
        try {
            if (on && screenOff) {
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(svc) else startService(svc)
            } else {
                stopService(svc)
            }
        } catch (e: Throwable) {
            // تعذّر تشغيل الخدمة (قيود النظام): يبقى العدّ بالأزرار والشاشة مضاءة
        }
    }

    // بوصلة القبلة: اتجاه أعلى الهاتف من الشمال الحقيقي (مع تصحيح الانحراف المغناطيسي للموقع).
    // المصدر الأفضل حسّاس متجه الدوران؛ وإن غاب (هواتف بلا جيروسكوب) نجرّب متجه الدوران المغناطيسي،
    // وإن غاب أيضًا نحسب الاتجاه من مقياس التسارع والمجال المغناطيسي مباشرة كما تفعل تطبيقات البوصلة.
    private var compassListener: SensorEventListener? = null
    private var compassAccuracy = 3

    // يحوّل مصفوفة الدوران إلى اتجاه بالدرجات مع مراعاة دوران الشاشة. وإن كان الهاتف قائمًا
    // (أعلاه نحو السماء) نستعمل اتجاه الكاميرا الخلفية بدل أعلى الهاتف، فلا يضطرب الاتجاه.
    private fun azimuthOf(rm: FloatArray, adj: FloatArray): Double {
        var ax = SensorManager.AXIS_X
        var ay = SensorManager.AXIS_Y
        val rotation = windowManager.defaultDisplay.rotation
        if (rotation == Surface.ROTATION_90) {
            ax = SensorManager.AXIS_Y
            ay = SensorManager.AXIS_MINUS_X
        } else if (rotation == Surface.ROTATION_180) {
            ax = SensorManager.AXIS_MINUS_X
            ay = SensorManager.AXIS_MINUS_Y
        } else if (rotation == Surface.ROTATION_270) {
            ax = SensorManager.AXIS_MINUS_Y
            ay = SensorManager.AXIS_X
        }
        SensorManager.remapCoordinateSystem(rm, ax, ay, adj)
        val hy = Math.hypot(adj[1].toDouble(), adj[4].toDouble())
        val hz = Math.hypot(adj[2].toDouble(), adj[5].toDouble())
        return if (hy >= hz) {
            Math.toDegrees(Math.atan2(adj[1].toDouble(), adj[4].toDouble()))
        } else {
            Math.toDegrees(Math.atan2(-adj[2].toDouble(), -adj[5].toDouble()))
        }
    }

    private fun startCompass(sink: EventChannel.EventSink, lat: Double, lng: Double) {
        stopCompass()
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val declination = try {
            GeomagneticField(lat.toFloat(), lng.toFloat(), 0f, System.currentTimeMillis()).declination
        } catch (e: Throwable) {
            0f
        }
        val rm = FloatArray(9)
        val adj = FloatArray(9)

        fun emit() {
            var az = azimuthOf(rm, adj) + declination
            az = (az % 360.0 + 360.0) % 360.0
            sink.success(mapOf("h" to az, "a" to compassAccuracy))
        }

        // ١) متجه الدوران (يحتاج جيروسكوبًا غالبًا)، ثم ٢) متجه الدوران المغناطيسي
        val rv = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sm.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (rv != null) {
            val listener = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent) {
                    SensorManager.getRotationMatrixFromVector(rm, event.values)
                    emit()
                }

                override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
                    compassAccuracy = accuracy
                }
            }
            compassListener = listener
            sm.registerListener(listener, rv, SensorManager.SENSOR_DELAY_UI)
            return
        }

        // ٣) مقياس التسارع + المجال المغناطيسي مع تنعيم بسيط
        val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val mag = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (acc == null || mag == null) {
            sink.error("no_sensor", "لا يوجد حسّاس اتجاه في هذا الجهاز", null)
            return
        }
        val g = FloatArray(3)
        val m = FloatArray(3)
        var hasG = false
        var hasM = false
        val alpha = 0.15f
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
                    for (i in 0..2) {
                        g[i] = if (hasG) g[i] + alpha * (event.values[i] - g[i]) else event.values[i]
                    }
                    hasG = true
                } else if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
                    for (i in 0..2) {
                        m[i] = if (hasM) m[i] + alpha * (event.values[i] - m[i]) else event.values[i]
                    }
                    hasM = true
                    if (hasG && SensorManager.getRotationMatrix(rm, null, g, m)) emit()
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
                if (sensor != null && sensor.type == Sensor.TYPE_MAGNETIC_FIELD) compassAccuracy = accuracy
            }
        }
        compassListener = listener
        sm.registerListener(listener, acc, SensorManager.SENSOR_DELAY_UI)
        sm.registerListener(listener, mag, SensorManager.SENSOR_DELAY_UI)
    }

    private fun stopCompass() {
        val l = compassListener ?: return
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        sm.unregisterListener(l)
        compassListener = null
    }

    // عند فتح التطبيق من إشعار الأذان (بملء الشاشة أو بالضغط) يُسمح له بالظهور فوق القفل وإضاءة الشاشة،
    // وتُرفع هذه الأعلام فور إغلاق شاشة الأذان أو مغادرتها كي لا يبقى التطبيق ظاهرًا فوق القفل.
    private fun applyLockFlags(i: Intent?) {
        val payload = i?.getStringExtra("payload") ?: return
        if (!payload.startsWith("adhan|")) return
        lockMode = true
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun clearLockFlags() {
        if (!lockMode) return
        lockMode = false
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(false)
            setTurnScreenOn(false)
        } else {
            window.clearFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        applyLockFlags(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        applyLockFlags(intent)
        super.onNewIntent(intent)
    }

    override fun onStop() {
        clearLockFlags()
        super.onStop()
    }

    private fun stopPlayer() {
        player?.let {
            try { it.stop() } catch (_: Exception) {}
            it.release()
        }
        player = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/adhan_preview")
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    val name = call.argument<String>("name")
                    val resId = if (name == null) 0 else resources.getIdentifier(name, "raw", packageName)
                    if (resId == 0) {
                        result.error("missing", "raw resource not found: " + name, null)
                    } else {
                        stopPlayer()
                        val mp = MediaPlayer.create(this, resId)
                        if (mp == null) {
                            result.error("create", "MediaPlayer.create failed", null)
                        } else {
                            mp.setOnCompletionListener {
                                stopPlayer()
                                ch.invokeMethod("completed", null)
                            }
                            player = mp
                            mp.start()
                            result.success(null)
                        }
                    }
                }
                "stop" -> {
                    stopPlayer()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/compass").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    val m = arguments as? Map<*, *>
                    val lat = (m?.get("lat") as? Number)?.toDouble() ?: 0.0
                    val lng = (m?.get("lng") as? Number)?.toDouble() ?: 0.0
                    startCompass(events, lat, lng)
                }

                override fun onCancel(arguments: Any?) {
                    stopCompass()
                }
            }
        )

        // شاشة الأذان فوق القفل
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/lock").setMethodCallHandler { call, result ->
            when (call.method) {
                "release" -> {
                    clearLockFlags()
                    result.success(null)
                }
                "finish" -> {
                    clearLockFlags()
                    moveTaskToBack(true)
                    result.success(null)
                }
                "unlock" -> {
                    val km = getSystemService(KeyguardManager::class.java)
                    if (Build.VERSION.SDK_INT >= 26 && km != null && km.isKeyguardLocked) {
                        km.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
                            override fun onDismissSucceeded() {
                                clearLockFlags()
                            }
                        })
                    } else {
                        clearLockFlags()
                    }
                    result.success(null)
                }
                "fsiAllowed" -> {
                    var ok = true
                    if (Build.VERSION.SDK_INT >= 34) {
                        try {
                            val nm = getSystemService(NotificationManager::class.java)
                            ok = NotificationManager::class.java.getMethod("canUseFullScreenIntent").invoke(nm) as Boolean
                        } catch (e: Throwable) {
                            ok = true
                        }
                    }
                    result.success(ok)
                }
                "fsiSettings" -> {
                    var opened = false
                    if (Build.VERSION.SDK_INT >= 34) {
                        try {
                            startActivity(
                                Intent("android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT", Uri.parse("package:" + packageName))
                            )
                            opened = true
                        } catch (e: Throwable) {
                            opened = false
                        }
                    }
                    result.success(opened)
                }
                else -> result.notImplemented()
            }
        }

        // مؤثرات المسبحة (نقرة الحبّة وجرس الاكتمال): SoundPool لزمن استجابة قصير
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/sfx").setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> {
                    val names = call.argument<List<String>>("names") ?: emptyList()
                    val sp = ensurePool()
                    for (n in names) {
                        if (sfxIds.containsKey(n)) continue
                        val resId = resources.getIdentifier(n, "raw", packageName)
                        if (resId != 0) sfxIds[n] = sp.load(this, resId, 1)
                    }
                    result.success(null)
                }
                "play" -> {
                    val name = call.argument<String>("name") ?: ""
                    val id = sfxIds[name]
                    if (id != null && sfxReady.contains(id)) {
                        pool?.play(id, 1f, 1f, 1, 0, 1f)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // أزرار الصوت للمسبحة + النطق + إبقاء الشاشة مضاءة
        val kc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/keys")
        keysChannel = kc
        KeysBridge.sink = {
            Handler(Looper.getMainLooper()).post { kc.invokeMethod("press", null) }
        }
        kc.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    setKeys(true, call.argument<Boolean>("screenOff") ?: false)
                    result.success(null)
                }
                "stop" -> {
                    setKeys(false, false)
                    result.success(null)
                }
                "speak" -> {
                    ensureTts()
                    val text = call.argument<String>("text") ?: ""
                    if (ttsState == "ready" && text.isNotEmpty()) {
                        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "tasbih")
                    }
                    result.success(ttsState)
                }
                "stopSpeak" -> {
                    tts?.stop()
                    result.success(null)
                }
                "ttsStatus" -> {
                    ensureTts()
                    result.success(ttsState)
                }
                "keepAwake" -> {
                    val on = call.argument<Boolean>("on") ?: false
                    if (on) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else if (!lockMode) {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // العدّ التنازلي كتحديث حي (أندرويد 16 فما فوق)؛ ما دونه يبقى الإشعار المضغوط من فلتر
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rafiq/live").setMethodCallHandler { call, result ->
            when (call.method) {
                "supported" -> result.success(LiveCountdown.supported(applicationContext))
                "schedule" -> {
                    val items = call.argument<List<Map<String, Any>>>("items") ?: emptyList()
                    LiveCountdown.schedule(applicationContext, items)
                    result.success(null)
                }
                "cancel" -> {
                    LiveCountdown.cancelAll(applicationContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        keysEnabled = false
        KeysBridge.sink = null
        try {
            stopService(Intent(this, TasbihKeysService::class.java))
        } catch (e: Throwable) {
        }
        tts?.stop()
        tts?.shutdown()
        tts = null
        stopPlayer()
        stopCompass()
        pool?.release()
        pool = null
        super.onDestroy()
    }
}
"""
LIVE_KOTLIN = """package __PKG__

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

// عدّ تنازلي للصلاة القادمة كإشعار "تحديث حي" على أندرويد 16 فما فوق.
// دوال API 36 تُستدعى بالانعكاس كي لا يتوقف البناء إن كان compileSdk أقدم.
object LiveCountdown {
    const val ACTION = "__PKG__.LIVE_COUNTDOWN"
    private const val CHANNEL = "live_countdown"
    private const val NOTIF_ID = 777001
    private const val REQ_BASE = 5000
    private const val PREFS = "live_countdown"

    fun supported(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < 36) return false
        return try {
            val nm = ctx.getSystemService(NotificationManager::class.java)
            NotificationManager::class.java.getMethod("canPostPromotedNotifications").invoke(nm) as Boolean
        } catch (e: Throwable) {
            false
        }
    }

    private fun pending(ctx: Context, index: Int, target: Long, name: String, existingOnly: Boolean): PendingIntent? {
        val intent = Intent(ctx, LiveCountdownReceiver::class.java)
            .setAction(ACTION)
            .putExtra("target", target)
            .putExtra("name", name)
        val mode = if (existingOnly) PendingIntent.FLAG_NO_CREATE else PendingIntent.FLAG_UPDATE_CURRENT
        return PendingIntent.getBroadcast(ctx, REQ_BASE + index, intent, mode or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun cancelAlarms(ctx: Context) {
        val am = ctx.getSystemService(AlarmManager::class.java)
        val count = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt("count", 0)
        for (i in 0 until count) {
            val pi = pending(ctx, i, 0L, "", true)
            if (pi != null) {
                am.cancel(pi)
                pi.cancel()
            }
        }
    }

    fun cancelAll(ctx: Context) {
        cancelAlarms(ctx)
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().clear().apply()
        ctx.getSystemService(NotificationManager::class.java).cancel(NOTIF_ID)
    }

    // items: [{at, target, name}] — at = متى يظهر الإشعار (0 = الآن)، target = لحظة الصلاة القادمة
    fun schedule(ctx: Context, items: List<Map<String, Any>>) {
        cancelAlarms(ctx)
        val arr = JSONArray()
        for (m in items) {
            arr.put(
                JSONObject()
                    .put("at", (m["at"] as Number).toLong())
                    .put("target", (m["target"] as Number).toLong())
                    .put("name", m["name"] as String)
            )
        }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString("items", arr.toString())
            .putInt("count", arr.length())
            .apply()
        arm(ctx, arr)
    }

    // بعد إعادة تشغيل الهاتف أو تحديث التطبيق تضيع المنبّهات، فنعيد ضبطها مما حُفظ
    fun rearm(ctx: Context) {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("items", null) ?: return
        arm(ctx, JSONArray(raw))
    }

    private fun arm(ctx: Context, arr: JSONArray) {
        val now = System.currentTimeMillis()
        val am = ctx.getSystemService(AlarmManager::class.java)
        var current: JSONObject? = null
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            val at = o.getLong("at")
            val target = o.getLong("target")
            if (target <= now) continue
            if (at <= now) {
                current = o
                continue
            }
            val pi = pending(ctx, i, target, o.getString("name"), false) ?: continue
            try {
                if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                } else {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                }
            } catch (e: SecurityException) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        }
        if (current != null) {
            post(ctx, current.getLong("target"), current.getString("name"))
        } else {
            ctx.getSystemService(NotificationManager::class.java).cancel(NOTIF_ID)
        }
    }

    fun post(ctx: Context, target: Long, name: String) {
        if (Build.VERSION.SDK_INT < 26) return
        val now = System.currentTimeMillis()
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (target <= now) {
            nm.cancel(NOTIF_ID)
            return
        }
        val channel = NotificationChannel(CHANNEL, "الوقت المتبقي للصلاة القادمة", NotificationManager.IMPORTANCE_LOW)
        channel.setSound(null, null)
        channel.enableVibration(false)
        nm.createNotificationChannel(channel)
        val icon = ctx.resources.getIdentifier("ic_stat_adhan", "drawable", ctx.packageName)
        val builder = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_dialog_info)
            .setContentTitle("الصلاة القادمة: " + name)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setWhen(target)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setTimeoutAfter(target - now + 60000L)
        val launch = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
        if (launch != null) {
            builder.setContentIntent(
                PendingIntent.getActivity(ctx, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            )
        }
        try {
            Notification.Builder::class.java
                .getMethod("setRequestPromotedOngoing", Boolean::class.javaPrimitiveType)
                .invoke(builder, true)
        } catch (e: Throwable) {
            // أندرويد أقدم أو الدالة غير متاحة: يبقى إشعارًا مضغوطًا عاديًا
        }
        nm.notify(NOTIF_ID, builder.build())
    }
}

class LiveCountdownReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == LiveCountdown.ACTION) {
            LiveCountdown.post(context, intent.getLongExtra("target", 0L), intent.getStringExtra("name") ?: "")
        } else {
            LiveCountdown.rearm(context)
        }
    }
}
"""

KEYS_KOTLIN = """package __PKG__

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager

// جسر بين الخدمة والواجهة: تضبطه MainActivity لتصل ضغطات الأزرار إلى Dart
object KeysBridge {
    @Volatile
    var sink: (() -> Unit)? = null
}

// خدمة أمامية تُبقي جلسة وسائط بصوت بعيد: النظام يوجّه إليها رفع/خفض الصوت والشاشة مطفأة.
// تعمل (جلسة نشطة وصمت متواصل) عند إطفاء الشاشة فقط، وتُعطَّل عند إضاءتها كي لا تتدخل في بقية التطبيقات.
class TasbihKeysService : Service() {
    private var session: MediaSession? = null
    private var track: AudioTrack? = null
    private var receiver: BroadcastReceiver? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        goForeground()
        if (session == null) setup()
        return START_NOT_STICKY
    }

    private fun goForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel("tasbih_keys", "المسبحة بأزرار الصوت", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "tasbih_keys") else Notification.Builder(this)
        val icon = resources.getIdentifier("ic_stat_adhan", "drawable", packageName)
        builder.setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_dialog_info)
            .setContentTitle("المسبحة تعدّ بأزرار الصوت")
            .setContentText("اضغط رفع الصوت أو خفضه للعدّ، حتى والشاشة مطفأة")
            .setOngoing(true)
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        if (launch != null) {
            builder.setContentIntent(
                PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            )
        }
        val n = builder.build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(7101, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(7101, n)
        }
    }

    private fun setup() {
        val s = MediaSession(this, "rafiq_tasbih_keys")
        s.setFlags(MediaSession.FLAG_HANDLES_MEDIA_BUTTONS or MediaSession.FLAG_HANDLES_TRANSPORT_CONTROLS)
        val vp = object : VolumeProvider(VolumeProvider.VOLUME_CONTROL_RELATIVE, 100, 50) {
            override fun onAdjustVolume(direction: Int) {
                if (direction != 0) main.post { KeysBridge.sink?.invoke() }
            }
        }
        s.setPlaybackToRemote(vp)
        s.setPlaybackState(
            PlaybackState.Builder()
                .setActions(0L)
                .setState(PlaybackState.STATE_PLAYING, 0L, 1f)
                .build()
        )
        session = s

        // صمت متواصل: يجعل النظام يعدّ التطبيق مشغّلًا للوسائط فيوجّه إليه أزرار الصوت
        val frames = 8000
        val t = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(8000)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(frames * 2)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
        t.write(ShortArray(frames), 0, frames)
        t.setLoopPoints(0, frames, -1)
        track = t

        val r = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == Intent.ACTION_SCREEN_OFF) activate() else deactivate()
            }
        }
        receiver = r
        val f = IntentFilter()
        f.addAction(Intent.ACTION_SCREEN_OFF)
        f.addAction(Intent.ACTION_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(r, f, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(r, f)
        }

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (pm.isInteractive) deactivate() else activate()
    }

    private fun activate() {
        session?.isActive = true
        try {
            track?.play()
        } catch (e: Throwable) {
        }
    }

    private fun deactivate() {
        session?.isActive = false
        try {
            track?.pause()
        } catch (e: Throwable) {
        }
    }

    override fun onDestroy() {
        receiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Throwable) {
            }
        }
        receiver = null
        try {
            track?.stop()
        } catch (e: Throwable) {
        }
        track?.release()
        track = null
        session?.release()
        session = null
        super.onDestroy()
    }
}
"""
acts = list((ROOT / "app/src/main").rglob("MainActivity.kt"))
if not acts:
    errors.append("لم أجد MainActivity.kt")
else:
    src = acts[0].read_text(encoding="utf-8")
    pm = re.search(r"^package\s+([\w.]+)", src, re.M)
    if not pm:
        errors.append("MainActivity.kt: لم أجد سطر package")
    else:
        acts[0].write_text(KOTLIN.replace("__PKG__", pm.group(1)), encoding="utf-8")
        (acts[0].parent / "LiveCountdown.kt").write_text(LIVE_KOTLIN.replace("__PKG__", pm.group(1)), encoding="utf-8")
        (acts[0].parent / "TasbihKeys.kt").write_text(KEYS_KOTLIN.replace("__PKG__", pm.group(1)), encoding="utf-8")
        print("✓ MainActivity: قناة معاينة الأذان من res/raw + LiveCountdown.kt (تحديث حي)")

# يمنع مقلّص الموارد من حذف أصوات الأذان (تُستدعى بالاسم النصي لا بمرجع مباشر)
raw = ROOT / "app/src/main/res/raw"
raw.mkdir(parents=True, exist_ok=True)
(raw / "keep.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@raw/adhan_*,@raw/tasbih_*" />\n',
    encoding="utf-8",
)
print("✓ res/raw/keep.xml")

# ───────────── الأيقونات والأصوات: من المستودع إلى res ─────────────
# tools/icons/<مجلد الهدف>__<الاسم>  ←  res/<مجلد الهدف>/<الاسم>
# assets/audio/adhan_*.mp3 و tasbih_*.wav  ←  res/raw  (أسماؤها حروف صغيرة وأرقام وشرطة سفلية فقط)
REPO = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "app/src/main/res"
icons = sorted((REPO / "tools/icons").glob("*__*"))
for f in icons:
    folder, name = f.name.split("__", 1)
    (RES / folder).mkdir(parents=True, exist_ok=True)
    shutil.copy2(f, RES / folder / name)
if not icons:
    errors.append("لا أيقونات في tools/icons (شغّل tools/make_icons.py)")
else:
    print(f"✓ أيقونات: {len(icons)} ملفًا")
(RES / "raw").mkdir(parents=True, exist_ok=True)
audio = []
for pat in ("adhan_*.mp3", "tasbih_*.wav"):
    audio += sorted((REPO / "assets/audio").glob(pat))
for f in audio:
    shutil.copy2(f, RES / "raw" / f.name)
if not audio:
    errors.append("لا ملفات صوت في assets/audio")
else:
    print(f"✓ أصوات في res/raw: {len(audio)} ملفًا")

if errors:
    print("✗ فشل التعديل:", *errors, sep="\n  - ")
    sys.exit(1)
