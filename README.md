# Win11 Linux 26.04

نظام Ubuntu 26.04 LTS بواجهة شبه ويندوز 11، فيه أجزاء من Raye Linux. ده مش ويندوز ومش من Microsoft.

## تنزيل الـ ISO
1. اضغط الزرار الأخضر **Code** ثم **Download ZIP** (حوالي 2.7 جيجا). ما تستخدمش `git clone`.
2. فك الضغط.
3. دوس مرتين على `make-iso.bat`. هيجمّع الأجزاء في ملف `Win11-Linux-26.04-amd64.iso` ويتأكد إنه سليم. لازم يكون فاضي عندك 9 جيجا تقريبًا.
4. احرق الـ ISO على فلاشة بـ [Rufus](https://rufus.ie).

SHA-256: `2cbd4383864acd75f9618a861dd504f3dbeb88365349135051eb37f6ee65f643`

الدليل الكامل (التثبيت والمميزات): [src/README-ar.md](src/README-ar.md)

## اتجرب إيه
الـ ISO دي اتقلّعت في جهاز وهمي (QEMU) ووصلت لسطح المكتب. **متجربش** تثبيتها على هارد، ولا على جهاز حقيقي، ولا تنزيل Raye Wine.
جرّبها من الفلاشة الأول وخد نسخة من ملفاتك قبل التثبيت.

## English
Ubuntu 26.04 LTS styled like Windows 11. Download ZIP, unzip, run `make-iso.bat` (Linux: `sh iso-parts/join.sh`).
Boot-tested in QEMU only; disk installation of this build was not tested.

## Source and licences
- Build scripts for this version are in `src/`. The other scripts in the root belong to the older 24.04 version.
- The system is built from Ubuntu packages and from Raye Linux components (GPL-3.0, source at https://github.com/Raye-Linux). Each package keeps its own licence under `/usr/share/doc/` on the installed system.
