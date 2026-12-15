# OnlyGameCardWolf

بازی حکم دوبعدی با رابط کاربری فارسی و زیرساخت آنلاین Cloudflare، ساخته‌شده با Godot 4.

## قابلیت‌های پیاده‌سازی‌شده

- ساخت اتاق خصوصی حکم دونفره یا چهارنفره
- ورود به اتاق با کد شش‌کاراکتری
- میز بازی دوبعدی، نمایش دست بازیکن و کارت‌های بازی‌شده
- انتخاب تصادفی حاکم و انتخاب خال حکم
- مسابقه هفت‌دستی؛ اولین تیمی که هفت دست ببرد برنده مسابقه است
- اعتبارسنجی نوبت و پیروی از خال در سمت سرور
- مخفی ماندن کارت‌های دست حریف
- صدور توکن اتصال و بازیابی صندلی با شناسه ثابت نصب
- چت در لابی و بعد از پایان بازی؛ چت حین بازی مسدود است

## اجرای پروژه

1. Godot 4.3 یا نسخه سازگار 4.x را نصب کنید.
2. پروژه را از Project Manager وارد کنید.
3. فایل `project.godot` را انتخاب کنید.
4. پروژه را اجرا کنید.

## زیرساخت آنلاین Cloudflare

Worker با نام `onlywolfcardgame-api` روی Cloudflare مستقر شده است.

- API: https://onlywolfcardgame-api.onlysingbox.workers.dev
- Health endpoint: https://onlywolfcardgame-api.onlysingbox.workers.dev/health
- Durable Objects با SQLite برای اتاق‌ها و یک مخزن مرکزی لیگ‌ها
- WebSocket برای همگام‌سازی زنده بازیکنان
- پروفایل ناشناس مبتنی بر شناسه دستگاه، آمار مسابقه و جدول امتیازات
- اتاق عمومی آماتور با حداکثر پنج اتاق منتظر در هر حالت بازی و پاک‌سازی اتاق‌های رهاشده
- بستن ماهانه رتبه‌بندی و نگهداری فهرست واجدان شرایط قرعه‌کشی
- کد Worker: `cloudflare/worker/`
- کلاینت Godot: `scripts/online_client.gd`

## خروجی اندروید

- تنظیمات خروجی در `export_presets.cfg` قرار دارد.
- گردش ساخت آزمایشی در `.github/workflows/android-apk.yml` قرار دارد.
- خروجی فعلی workflow از نوع Debug است؛ ساخت Release قابل نصب روی نسخه قبلی نیازمند کلید امضای Release اصلی پروژه است.

## موارد باقی‌مانده پیش از انتشار

- Matchmaking کامل و پرکردن خودکار اتاق‌ها
- حساب کاربری تأییدشده، بازیابی حساب و فهرست دوستان
- تطبیق کامل قوانین حکم دونفره با نسخه آفلاین و آزمون چنددستگاهی
- محدودسازی درخواست‌ها، گزارش تخلف و کنترل سوءاستفاده
- آزمون end-to-end چند دستگاه و ساخت APK Release با کلید امضای اصلی

این شاخه، نسخه توسعه‌ای زیرساخت آنلاین و رابط دوبعدی است و هنوز نسخه نهایی انتشار محسوب نمی‌شود.

## League system (development foundation)

- Eight tiers are defined for both online modes: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Five public room slots are configured for each league and mode; abandoned waiting rooms expire after one hour.
- Amateur is free. Leagues 2-8 use a fixed access fee only; no match stakes, loser deductions, player transfers, or betting balance.
- Payment collection is disabled until legal/provider review.
- Monthly draw candidates are selected from the top five by that month's earned points in each paid league and mode. Amateur is excluded.
- A draw is blocked until there are at least 70 unique eligible player IDs. If a month closes below 70, candidates carry forward; repeated players count once. The first draw can therefore occur in month three or later.
- Draw execution and prizes remain disabled pending legal review. The rule helper is in `cloudflare/worker/league_rules.js`.

## Important implementation status

The league catalogue, anonymous device-based profiles, server-verified match results, statistics, public room listing, monthly rankings and candidate carry-forward are implemented in the development branch. Worker version 4 is deployed with the LeagueStore Durable Object binding and monthly cron trigger. Full account authentication, paid-league access/payment entitlements, anti-cheat review, multilingual UI, full queue matchmaking and actual draw execution are not complete. The public API and WebSocket routes still need end-to-end testing on real devices. GitHub Actions has not produced an APK artifact because its jobs repeatedly failed before any steps started; no installable APK is available yet.
