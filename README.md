# OnlyGameCardWolf

بازی حکم دوبعدی با رابط کاربری فارسی و زیرساخت آنلاین Cloudflare، ساخته‌شده با Godot 4.

## قابلیت‌های پیاده‌سازی‌شده

- ساخت اتاق خصوصی حکم دونفره یا چهارنفره
- ورود به اتاق با کد شش‌کاراکتری
- میز بازی دوبعدی، نمایش دست بازیکن و کارت‌های بازی‌شده
- انتخاب تصادفی حاکم و انتخاب خال حکم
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
- Durable Objects با ذخیره‌سازی SQLite برای هر اتاق
- WebSocket برای همگام‌سازی زنده بازیکنان
- کد Worker: `cloudflare/worker/`
- کلاینت Godot: `scripts/online_client.gd`

## خروجی اندروید

- تنظیمات خروجی در `export_presets.cfg` قرار دارد.
- گردش ساخت آزمایشی در `.github/workflows/android-apk.yml` قرار دارد.
- خروجی فعلی workflow از نوع Debug است؛ ساخت Release قابل نصب روی نسخه قبلی نیازمند کلید امضای Release اصلی پروژه است.

## موارد باقی‌مانده پیش از انتشار

- فهرست اتاق‌های عمومی و Matchmaking خودکار
- حساب کاربری، پروفایل، دوستان و رتبه‌بندی
- تکمیل مسابقه چنددستی تا ۷ دست و تطبیق دقیق قوانین حکم دونفره با نسخه آفلاین قبلی
- محدودسازی درخواست‌ها، گزارش تخلف و کنترل سوءاستفاده
- آزمون end-to-end چند دستگاه و ساخت APK Release با کلید امضای اصلی

این شاخه، نسخه توسعه‌ای زیرساخت آنلاین و رابط دوبعدی است و هنوز نسخه نهایی انتشار محسوب نمی‌شود.

## League system (development foundation)

- Eight tiers are defined for both online modes: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Five room slots are configured for each league and mode.
- Amateur is free. Leagues 2-8 use a fixed access fee only; no match stakes, loser deductions, player transfers, or betting balance.
- Payment collection is disabled until legal/provider review.
- Monthly draw candidates are selected from the top five of each paid league in each mode. Amateur is excluded.
- A draw is blocked until there are at least 70 unique eligible player IDs. If a month closes below 70, candidates carry forward; repeated players count once. The first draw can therefore occur in month three or later.
- Draw execution and prizes remain disabled pending legal review. The rule helper is in `cloudflare/worker/league_rules.js`.

## Important implementation status

The league catalogue and eligibility/carry-forward helper are in the development branch. Anonymous device-based profiles, server-verified match results, rankings, public room listing and candidate carry-forward are implemented in the development branch. Full account authentication, paid-league access/payment entitlements, anti-cheat review, multilingual UI, and actual draw execution are not complete. The existing deployed Worker has not yet been redeployed with these latest branch changes. Do not treat the new league rules as live until deployment and API tests pass.
