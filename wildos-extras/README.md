# حاجاتنا فوق Wild OS

`win11-extras_1.0_all.deb` بيضيف على Wild OS:

- **مساعد Claude**: نافذة دردشة، وأمر `ask` في الترمنال. محتاج مفتاح API بتاعك من console.anthropic.com (الاستخدام بفلوس). المساعد بيجاوب بس ومش بينفذ أوامر.
- **Command Prompt**: أوامر ويندوز (`dir`, `ipconfig`, `winget` ...). بتفتحه من قائمة البداية أو تكتب `cmd`.

## التثبيت

1. حمّل Wild OS من https://wildos.io/download وثبّته (في VMware: فعّل Accelerate 3D graphics، رام 4 جيجا على الأقل، هارد 40 جيجا).
2. جوه Wild OS حمّل ملف الـ `.deb` ودوس عليه ضغطتين، واختار Install.
3. لو الضغطتين مشتغلوش، افتح Terminal في فولدر Downloads واكتب:

       sudo apt install ./win11-extras_1.0_all.deb

اتجرّب التثبيت والأوامر على Ubuntu 24.04 ببرامج بديلة لبرامج Wild OS، **ولسه متجرّبش على Wild OS نفسه**.

بناء الملف من المصدر: `bash wildos-extras/build.sh`
