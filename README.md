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

- Eight league tiers are defined for both online modes: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Five room slots are configured for each league and mode.
- Amateur is free; paid tiers are catalogued but payment is disabled.
- The Worker exposes `GET /api/leagues?mode=2` and `GET /api/leagues?mode=4`.
- Monthly qualification rules are documented in `docs/league-system.md`: top five from each of seven paid leagues in each mode, up to 70 candidates total. Amateur is excluded.
- Monthly draw payout and cash/crypto rewards are not active. No player-to-player stake or cash balance is implemented.
- The league catalogue and qualification helper are in `cloudflare/worker/league_rules.js`.

## Important implementation status

The league catalogue and rules are now in the development branch, but live league matchmaking, room allocation, server-side player ranking storage, monthly draw execution, multilingual UI, and payment/access entitlement integration are not complete yet. The existing deployed Worker has not yet been redeployed with these latest branch changes. Do not treat the new league endpoint as live until deployment and API tests pass.
