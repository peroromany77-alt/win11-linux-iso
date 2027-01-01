# تحديثات Win11 Linux

الفرع ده هو قناة التحديثات للنسخ المتسطبة على الجهاز. التحديثات موقّعة، والجهاز بيرفض أي حاجة توقيعها غلط.

## مرة واحدة بس، على النسخة القديمة
افتح cmd أو Terminal واكتب السطرين دول:

```
curl -fLO https://raw.githubusercontent.com/peroromany77-alt/win11-linux-iso/updates/install-updates.sh
sudo sh install-updates.sh
```

وبعد ما يخلص اعمل Restart.

## بعد كده
أي تحديث جديد بيظهر لوحده في Windows Update. دوس **Update and restart**.

- محتاج إنترنت، ومساحة فاضية 4 جيجا على الأقل في أول مرة.
- لازم تكون متسطبة على الهارد، مش شغالة من الفلاشة.
- مش بيشتغل على النسخة القديمة المبنية على 24.04.
- لو حصلت مشكلة: شغّل **Report a problem** من قائمة Start وابعت الملف.
