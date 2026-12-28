<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>سياسة الخصوصية وحماية البيانات | تطبيق وِرد</title>
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">
    <link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;600;700;800;900&display=swap" rel="stylesheet">
    <style>
        :root {
            --primary: #0F4328;
            --accent: #D4AF37;
            --bg: #0A140F;
            --surface: #122119;
            --text: #F4F7F5;
            --text-muted: #A3B8AD;
            --border: rgba(212, 175, 55, 0.2);
        }
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Cairo', sans-serif; }
        body { background: var(--bg); color: var(--text); line-height: 1.8; padding: 40px 20px; }
        .container { max-width: 860px; margin: 0 auto; background: var(--surface); border: 1px solid var(--border); border-radius: 24px; padding: 40px; box-shadow: 0 10px 40px rgba(0,0,0,0.5); }
        .header { display: flex; align-items: center; gap: 16px; margin-bottom: 30px; border-bottom: 1px solid rgba(255,255,255,0.1); padding-bottom: 20px; }
        .header img { width: 54px; height: 54px; border-radius: 50%; background: #fff; padding: 3px; }
        .header h1 { font-size: 26px; font-weight: 800; color: #fff; }
        .header p { font-size: 13px; color: var(--accent); }
        h2 { font-size: 20px; color: var(--accent); margin: 28px 0 12px; font-weight: 700; }
        p, li { font-size: 15px; color: var(--text-muted); margin-bottom: 12px; }
        ul { margin-right: 24px; margin-bottom: 16px; }
        .highlight-box { background: rgba(212, 175, 55, 0.08); border-right: 4px solid var(--accent); padding: 14px 18px; border-radius: 8px; margin: 20px 0; }
        a.back-btn { display: inline-flex; align-items: center; gap: 8px; margin-bottom: 24px; color: var(--accent); font-weight: bold; font-size: 14px; text-decoration: none; }
        a.back-btn:hover { text-decoration: underline; }
    </style>
</head>
<body>
    <div class="container">
        <a href="/" class="back-btn">← العودة إلى الصفحة الرئيسية</a>
        
        <div class="header">
            <img src="{{ asset('images/logo.png') }}" alt="شعار تطبيق وِرد">
            <div>
                <h1>سياسة الخصوصية وحماية بيانات المستخدم</h1>
                <p>تطبيق وِرد (Wird) • آخر تحديث: ديسمبر 2026</p>
            </div>
        </div>

        <div class="highlight-box">
            <strong>ميثاق الأمانة والخصوصية:</strong> تطبيق «وِرد» مصمم انطلاقاً من المبادئ والقيم الإسلامية؛ خصوصيتك وسلامة بياناتك الدينية والشخصية أمانة في أعناقنا، ولا يتم بيع أو تأجير أو مشاركة أي بيانات مع أي جهة إعلانية أو تجارية إطلاقاً.
        </div>

        <h2>1. المعلومات التي نجمعها</h2>
        <p>يقتصر جمع البيانات في التطبيق على ما هو ضروري للغاية لتشغيل الميزات وتقديم التجربة المطلوبة:</p>
        <ul>
            <li><strong>بيانات الحساب:</strong> الاسم، البريد الإلكتروني، وكلمة المرور المشفرة (تستخدم فقط لإنشاء حسابك وحفظ ختماتك وأورادك سحابياً للوصول إليها من أجهزتك).</li>
            <li><strong>سجلات العبادة والأوراد:</strong> عدد الصفحات المقروءة، أسماء الأوراد المخصصة، سجلات الختمات، ومحاسبة النفس اليومية (تُخزن مشفرة لحساب تقدمك الخاص).</li>
            <li><strong>تفضيلات التطبيق:</strong> لغة الواجهة (العربية/الإنجليزية)، المظهر (فاتح/داكن)، ونوع رنة المنبه المختارة.</li>
        </ul>

        <h2>2. أذونات الجهاز (Device Permissions) وكيفية استخدامها</h2>
        <p>يتطلب التطبيق بعض الصلاحيات الأساسية لتقديم وظائفه، واستخدامها مقيد وصارم كالتالي:</p>
        <ul>
            <li><strong>صلاحية الموقع الجغرافي (Location):</strong> تُستخدم حصرياً لحساب مواقيت الصلاة الدقيقة واتجاه القبلة حسب مدينتك. لا يتم تتبع موقعك الجغرافي في الخلفية ولا يتم إرساله لأي جهة خارجية.</li>
            <li><strong>صلاحية الميكروفون والتعرف على الصوت (Microphone & Speech Recognition):</strong> تُستخدم فقط داخل ميزة «الحفظ والتسميع القرآني» والتحقق الصوتي من الأذكار. في الوضع المحلي تتم المعالجة على جهازك مباشرة، وفي وضع التسميع السحابي الاختياري تُرسل مقاطع صوتية قصيرة مشفرة عبر HTTPS لمطابقة الآيات لحظياً ويتم التخلص منها فوراً دون تسجيلها أو تخزينها على أي خادم.</li>
            <li><strong>صلاحية الإشعارات والمنبه الدقيق (Exact Alarms & Notifications):</strong> لتذكيرك بمواعيد الأوراد والصلوات والأذان في وقتها الدقيق.</li>
            <li><strong>صلاحية إمكانية الوصول (AccessibilityService API — اختيارية على أندرويد):</strong> تُستخدم حصرياً ومحلّياً على الجهاز لقراءة اسم التطبيق المفتوح حالياً أو نص البحث في المتصفح بهدف حظر التطبيقات المشتتة والمحتوى غير اللائق الذي يختاره المستخدم بنفسه أثناء أوقات الصلاة والورد. لا يتم جمع أو نقل أو مشاركة أي بيانات من هذه الخدمة مع أي جهة خارجية.</li>
            <li><strong>خدمة الـ VPN المحلي (VpnService — اختيارية على أندرويد):</strong> تُستخدم لإنشاء فلتر DNS محلي على الجهاز فقط (عبر خوادم عائلية آمنة مثل Cloudflare Family) لحجب المواقع غير اللائقة، ولا يتم توجيه أو تسجيل حركة الإنترنت الخاصة بك على خوادمنا.</li>
        </ul>

        <h2>3. أمن البيانات والتشفير</h2>
        <p>نستخدم أعلى معايير الحماية التقنية لحماية معلوماتك:</p>
        <ul>
            <li>يتم تشفير كافة الاتصالات بين التطبيق وخوادمنا باستخدام بروتوكول <strong>HTTPS / TLS 1.3</strong>.</li>
            <li>تُخزن توكنات الدخول والبيانات الحساسة محلياً باستخدام مستودعات التشفير الآمنة للنظام (Android Keystore و iOS Keychain).</li>
            <li>كلمات المرور تُشفر باستخدام خوارزميات التجزئة القوية (Bcrypt) ولا يمكن لأحد قراءتها بما في ذلك مطورو النظام.</li>
        </ul>

        <h2>4. حذف الحساب والبيانات (Account & Data Deletion)</h2>
        <p>تماشياً مع سياسات متجر Google Play ومتجر Apple App Store، نمنحك السيطرة الكاملة على بياناتك:</p>
        <ul>
            <li>يمكنك حذف حسابك وكافة البيانات المرتبطة به نهائياً بضغطة زر واحدة من داخل التطبيق: <strong>الإعدادات > حذف الحساب</strong>.</li>
            <li>كما يمكنك طلب الحذف عبر موقعنا الرسمي من خلال صفحة: <a href="/delete-account" style="color: var(--accent); font-weight: bold;">طلب حذف الحساب والبيانات</a>.</li>
            <li>عند طلب الحذف، تُحذف جميع سجلاتك (الأوراد، الختمات، سجلات الحفظ، التسبيح، محاسبة النفس، إعدادات الصلاة والحماية، والملفات الصوتية المرفوعة) نهائياً من خوادمنا دون أي إمكانية للاسترجاع.</li>
        </ul>

        <h2>5. الإعلانات والجهات الخارجية</h2>
        <p>تطبيق «وِرد» خالٍ تماماً 100% من أي إعلانات تجارية (No Ads). لا ندمج أي حزم برمجية خاصة بشركات الإعلانات أو شبكات تتبع سلوك المستخدمين.</p>

        <h2>6. التواصل والدعم الفني</h2>
        <p>إذا كانت لديك أي استفسارات أو ملاحظات بخصوص سياسة الخصوصية، يسعدنا تواصلك معنا مباشرة عبر البريد الإلكتروني الرسمي:</p>
        <p style="direction: ltr; text-align: right; color: var(--accent); font-weight: bold;">support@ordrna.com</p>
    </div>
</body>
</html>
