# Gym Tracker

تطبيق ويب بسيط لتسجيل تمارين الجيم: **التمارين (exercises)، المجموعات (sets)، التكرارات (reps)، والوزن (weight)**.
مبني بـ HTML + JavaScript وقاعدة بيانات وتسجيل دخول من **Supabase**.

## الملفات

| الملف | الوظيفة |
|---|---|
| `supabase/schema.sql` | الجداول `exercises` و `workouts` و `sets` مع Row Level Security |
| `config.js` | رابط مشروع Supabase والمفتاح العام (anon key) |
| `index.html` | الواجهة |
| `app.js` | المنطق: تسجيل الدخول، التمارين، المجموعات، السجل |

## البيانات

- **exercises**: اسم التمرين (مثلاً Bench Press).
- **workouts**: تمرين بتاريخ معيّن وعنوان اختياري.
- **sets**: مجموعة واحدة = تمرين + رقم المجموعة + التكرارات + الوزن بالكيلوغرام (اختياري).

كل مستخدم يرى بياناته فقط بفضل سياسات RLS في `schema.sql`.

## الإعداد

1. أنشئ مشروعاً جديداً في [supabase.com](https://supabase.com).
2. من **SQL Editor** شغّل محتوى `supabase/schema.sql` كاملاً، ثم `supabase/migrations/0002_backend_validation.sql` (التحقق على مستوى قاعدة البيانات).
3. من **Project Settings → API** انسخ:
   - Project URL
   - anon public key
4. ضعهما في `config.js`.
5. من **Authentication → Providers** تأكد أن Email مفعّل.
   إذا أردت الدخول مباشرة بدون تأكيد بريد، عطّل "Confirm email" من الإعدادات.

## التشغيل محلياً

لازم تشغيله عبر سيرفر محلي (ES modules لا تعمل من `file://`):

```powershell
cd "C:\Users\Lenovo\The Story Machine\gym-tracker"
npx serve .
```

ثم افتح الرابط الذي يظهر (غالباً `http://localhost:3000`).

## النشر (اختياري)

أي استضافة ثابتة تكفي: Vercel أو Netlify أو GitHub Pages. فقط ارفع المجلد.
