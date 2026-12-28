<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>طلب حذف الحساب والبيانات | تطبيق وِرد</title>
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">
    <link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;600;700;800;900&display=swap" rel="stylesheet">
    <style>
        :root {
            --primary: #0F4328;
            --accent: #D4AF37;
            --error: #E53935;
            --bg: #0A140F;
            --surface: #122119;
            --text: #F4F7F5;
            --text-muted: #A3B8AD;
            --border: rgba(212, 175, 55, 0.2);
        }
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Cairo', sans-serif; }
        body { background: var(--bg); color: var(--text); line-height: 1.8; padding: 40px 20px; }
        .container { max-width: 760px; margin: 0 auto; background: var(--surface); border: 1px solid var(--border); border-radius: 24px; padding: 40px; box-shadow: 0 10px 40px rgba(0,0,0,0.5); }
        .header { display: flex; align-items: center; gap: 16px; margin-bottom: 24px; border-bottom: 1px solid rgba(255,255,255,0.1); padding-bottom: 20px; }
        .header img { width: 50px; height: 50px; border-radius: 50%; background: #fff; padding: 3px; }
        h1 { font-size: 24px; font-weight: 800; color: #fff; }
        p, li { font-size: 15px; color: var(--text-muted); margin-bottom: 12px; }
        .step-box { background: rgba(255, 255, 255, 0.04); border-radius: 14px; padding: 18px 22px; margin-bottom: 18px; border: 1px solid rgba(255,255,255,0.08); }
        .step-title { font-weight: 800; color: var(--accent); margin-bottom: 6px; font-size: 16px; }
        .btn-delete { display: inline-block; background: var(--error); color: #fff; font-weight: 800; padding: 12px 26px; border-radius: 12px; border: none; cursor: pointer; text-decoration: none; font-size: 14px; }
        .btn-delete:hover { background: #C62828; }
        a.back-btn { display: inline-flex; align-items: center; gap: 8px; margin-bottom: 24px; color: var(--accent); font-weight: bold; font-size: 14px; text-decoration: none; }
    </style>
</head>
<body>
    <div class="container">
        <a href="/" class="back-btn">← العودة إلى الصفحة الرئيسية</a>

        <div class="header">
            <img src="{{ asset('images/logo.png') }}" alt="شعار تطبيق وِرد">
            <div>
                <h1>إجراءات وطلب حذف الحساب والبيانات</h1>
                <p style="font-size: 13px; color: var(--accent);">تطبيق وِرد (Wird) • متوافق مع سياسات Google Play و App Store</p>
            </div>
        </div>

        <p>نحترم خصوصيتك وسيطرتك الكاملة على حسابك. إذا قررت التوقف عن استخدام تطبيق «وِرد»، يمكنك حذف حسابك وكافة بياناتك نهائياً من خوادمنا عبر أحد الخيارين التاليين:</p>

        <div class="step-box">
            <div class="step-title">الخيار الأول: الحذف الفوري المباشر من داخل التطبيق (موصى به)</div>
            <p>1. افتح تطبيق «وِرد» على هاتفك.</p>
            <p>2. توجه إلى تبويب <strong>الملف الشخصي والإعدادات</strong> (أيقونة الملف الشخصي في أسفل الشاشة).</p>
            <p>3. انزل إلى أسفل الصفحة واضغط على <strong>«حذف الحساب»</strong> باللون الأحمر.</p>
            <p>4. أكّد العملية، وسيتم فوراً حذف حسابك وتوكنات الدخول وسجلاتك نهائياً وبلا رجعة.</p>
        </div>

        <div class="step-box">
            <div class="step-title">الخيار الثاني: الحذف الفوري عبر الويب (بدون فتح التطبيق)</div>
            <p>إذا قمت بإلغاء تثبيت التطبيق وترغب في حذف حسابك وبياناتك فوراً، أدخل البريد الإلكتروني وكلمة المرور المسجلين في حسابك:</p>

            @if (session('status'))
                <div style="background: rgba(16, 185, 129, 0.14); border: 1px solid rgba(16, 185, 129, 0.45); color: #A7F3D0; border-radius: 12px; padding: 12px 16px; margin: 14px 0; font-weight: 700;">
                    {{ session('status') }}
                </div>
            @endif

            @if ($errors->any())
                <div style="background: rgba(229, 57, 53, 0.14); border: 1px solid rgba(229, 57, 53, 0.45); color: #FFCDD2; border-radius: 12px; padding: 12px 16px; margin: 14px 0;">
                    {{ $errors->first() }}
                </div>
            @endif

            <form id="delete-account-form" method="POST" action="/delete-account" style="margin-top: 14px; display: flex; flex-direction: column; gap: 12px;">
                @csrf
                <input type="email" name="email" value="{{ old('email') }}" required placeholder="البريد الإلكتروني المسجل" style="width: 100%; padding: 12px 14px; border-radius: 10px; border: 1px solid rgba(255,255,255,0.16); background: rgba(0,0,0,0.25); color: #fff; font-size: 14px;">
                <input type="password" name="password" required placeholder="كلمة المرور" style="width: 100%; padding: 12px 14px; border-radius: 10px; border: 1px solid rgba(255,255,255,0.16); background: rgba(0,0,0,0.25); color: #fff; font-size: 14px;">
                <div>
                    <button type="submit" class="btn-delete">حذف الحساب نهائياً الآن</button>
                </div>
            </form>
        </div>

        <div class="step-box">
            <div class="step-title">الخيار الثالث: تقديم طلب حذف عبر البريد الإلكتروني (لحسابات Google)</div>
            <p>إذا سجلت الدخول عبر حساب Google ولم تكن لديك كلمة مرور محلية، أرسل رسالة من البريد الإلكتروني المسجل في حسابك إلى:</p>
            <p style="direction: ltr; text-align: right; font-weight: bold; color: var(--accent);">
                support@ordrna.com
            </p>
            <p>مع كتابة عنوان الرسالة: <strong>«طلب حذف حساب تطبيق وِرد»</strong>، وسيتم تنفيذ طلبك وحذف بياناتك بالكامل خلال 48 ساعة وإشعارك بالتأكيد.</p>
        </div>

        <div style="background: rgba(229, 57, 53, 0.1); border: 1px solid rgba(229, 57, 53, 0.3); border-radius: 12px; padding: 14px 18px; margin-top: 24px;">
            <strong style="color: #FF8A80;">ما الذي يتم حذفه؟</strong>
            <p style="margin-top: 6px; font-size: 13.5px; margin-bottom: 0;">يتم حذف: الاسم، البريد الإلكتروني، سجلات القراءة والختمات، الأوراد المخصصة، سجلات التسبيح ومحاسبة النفس، إحصائيات الحفظ، إعدادات الصلاة والحماية، وأي ملفات صوتية مخصصة قمت برفعها. لا نحتفظ بأي نسخة احتياطية من بياناتك بعد إتمام الحذف.</p>
        </div>
    </div>
    <script src="{{ asset('js/delete-account.js') }}" defer></script>
</body>
</html>
