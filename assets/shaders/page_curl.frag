#version 460 core
#include <flutter/runtime_effect.glsl>

// التواء صفحة المصحف: التحويل عكسي — لكل بكسل نحسب أي نقطة من الورقة تظهر عنده.
// الفضاء القانوني: الثنية تبدأ من الحافة اليمنى وتتحرك يسارًا؛ عند uDir > 0
// نعكس المحور فتبدأ الثنية من اليسار (الصفحة التالية في الكتاب العربي).
//
// الواقعية:
// - الظلال تتبع «ارتفاع» الورقة (lift): صغيرة وخفيفة في أول التقليب، أقصاها في المنتصف،
//   وتتلاشى عند الاكتمال؛ فلا تظهر فجأة ولا بحجم ثابت.
// - خط الثنية غير مستقيم تمامًا: يميل نحو الجهة التي فيها الإصبع (uTilt)، وفيه تموّج وارتجاف
//   خفيف يتغيّر مع التقدّم وبذرة عشوائية لكل تقليبة (uSeed)، ويتغيّر نصف القطر قليلًا على طوله.

uniform vec2 uSize;
uniform float uProgress;   // 0 مسطّحة .. 1 انقلبت كاملة
uniform float uDir;        // +1 تالية، -1 سابقة
uniform float uRadius;     // نصف قطر الثنية (نسبة من العرض)
uniform vec3 uPaper;       // لون ظهر الورقة
uniform float uTilt;       // ميل الثنية (موجب: الطرف العلوي يسبق)
uniform float uSeed;       // بذرة عشوائية 0..1 لكل تقليبة
uniform sampler2D uTexture;

out vec4 fragColor;

const float PI = 3.14159265;

float toU(float s) {
  if (uDir > 0.0) {
    return 1.0 - s;
  }
  return s;
}

vec4 pageAt(float s, float y) {
  return texture(uTexture, vec2(toU(s), y));
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float x = uv.x;
  if (uDir > 0.0) {
    x = 1.0 - uv.x;
  }
  float y = uv.y;
  float p = clamp(uProgress, 0.0, 1.0);

  // غلاف يخمد الميل والتموّج في أول التقليب وآخره، فلا تقفز الثنية عند الظهور أو الاختفاء
  float env = smoothstep(0.0, 0.18, p) * (1.0 - smoothstep(0.78, 1.0, p));
  // ارتفاع الورقة عن الصفحة: 0 في البداية والنهاية، 1 في المنتصف
  float lift = pow(sin(PI * p), 0.8);

  // عشوائية: تموّج بطيء + ارتجاف أسرع، كلاهما يتحرك مع التقدّم
  float ph = uSeed * 6.2831853;
  float wob = sin(y * 8.0 + ph + p * 6.0) * 0.6
      + sin(y * 21.0 - ph * 1.7 + p * 11.0) * 0.4;
  float shake = (wob * 0.010 + uTilt * (y - 0.5)) * env;

  // نصف قطر الثنية يتغيّر قليلًا على طول الورقة
  float r = uRadius * (1.0 + 0.22 * sin(y * 5.0 + ph * 1.3 + p * 4.0) * env);

  // خط الثنية: من الحافة (1) إلى خارج الشاشة (-r) فيختفي الملفوف كله
  float c = 1.0 - p * (1.0 + uRadius) + shake;

  vec4 col = vec4(0.0);

  // ١) الجزء المسطّح (الوجه الأمامي)
  if (x <= c) {
    col = pageAt(x, y);
  }

  // ٢) ظهر الورقة المسطّح فوقه إن امتدت الورقة بعد نصف الأسطوانة
  float flatEnd = 2.0 * c + PI * r - 1.0;
  if (x <= c) {
    float s = 2.0 * c + PI * r - x;
    if (s <= 1.0) {
      vec4 t = pageAt(s, y);
      vec3 back = mix(uPaper * 0.94, t.rgb * 0.92, 0.14);
      col = vec4(back, 1.0);
    } else if (flatEnd < c && col.a > 0.0) {
      // ظل حافة الظهر المطوي على الوجه: يضيق ويخفّ مع قلّة الارتفاع
      float d = flatEnd - x;
      float w = 0.02 + 0.06 * lift;
      if (d > 0.0 && d < w) {
        col.rgb *= 1.0 - 0.30 * lift * (1.0 - d / w);
      }
    }
  }

  // ٣) قوس الأسطوانة
  if (x >= c && x <= c + r) {
    float k = clamp((x - c) / r, 0.0, 1.0);
    float th1 = asin(k);

    float s1 = c + r * th1;
    if (s1 >= 0.0 && s1 <= 1.0) {
      vec4 t = pageAt(s1, y);
      float shade = mix(1.0, 0.80, th1 / (PI * 0.5));
      col = vec4(t.rgb * shade, t.a);
    }

    float th2 = PI - th1;
    float s2 = c + r * th2;
    if (s2 >= 0.0 && s2 <= 1.0) {
      vec4 t = pageAt(s2, y);
      float lit = mix(0.78, 1.0, (th2 - PI * 0.5) / (PI * 0.5));
      vec3 back = mix(uPaper, t.rgb, 0.14) * lit * 0.95;
      col = vec4(back, 1.0);
    }
  }

  // ٤) ظل الورقة المرفوعة على الصفحة التي تحتها (حيث لا ورقة).
  // عرضه وقوّته يتناسبان مع الارتفاع: خفيف وضيّق في البداية، واسع وأغمق في المنتصف،
  // ثم يزول. ويتلاشى تدريجيًا بلا حافة قاسية (لا «انفجار»).
  if (x > c + r) {
    float d = x - (c + r);
    float w = 0.02 + 0.20 * lift;
    float fall = 1.0 - smoothstep(0.0, w, d);
    float sh = 0.46 * lift * fall * fall;
    col = vec4(0.0, 0.0, 0.0, sh);
  }

  // الألوان هنا مضروبة مسبقًا في الشفافية (premultiplied) كما يتوقع فلتر
  fragColor = col;
}
