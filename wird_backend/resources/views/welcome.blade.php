<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>تطبيق وِرد | زادُك اليومي من القرآن والحديث والذكر وحصن استقامتك</title>
    
    <!-- Meta tags for SEO & Social Sharing -->
    <meta name="description" content="تطبيق وِرد - التطبيق الإسلامي الشامل لتنظيم الختمة القرآنية، متابعة الأوراد اليومية، حفظ القرآن بالتكرار الصوتي، ودرع حماية متقدم من المشتتات والفتن.">
    <meta name="keywords" content="تطبيق ورد, ختمة القرآن, أوراد يومية, حفظ القرآن, مواقيت الصلاة, درع الحماية, أذكار المسلم, محاسبة النفس">
    <meta property="og:title" content="تطبيق وِرد | رفيقك اليومي للثبات على الطاعة">
    <meta property="og:description" content="زادُك اليومي من القرآن والحديث والذكر مع درع حماية ذكي لحفظ وقتك واستقامتك.">
    <meta property="og:image" content="{{ asset('images/logo.png') }}">
    <meta property="og:url" content="https://wird.ordrna.com">
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">

    <!-- Google Fonts: Cairo & Amiri -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Amiri:ital,wght@0,400;0,700;1,400&family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">

    <style>
        :root {
            --primary-dark: #0A140F;
            --primary: #0F4328;
            --primary-light: #166534;
            --primary-gradient: linear-gradient(135deg, #0F4328 0%, #175435 50%, #0B331E 100%);
            --accent: #D4AF37;
            --accent-light: #F3E5AB;
            --accent-glow: rgba(212, 175, 55, 0.25);
            --bg: #08100C;
            --surface: #101F17;
            --surface-card: #15271E;
            --surface-hover: #1C3328;
            --text-main: #F4F7F5;
            --text-muted: #9EBAAB;
            --border: rgba(212, 175, 55, 0.15);
            --border-subtle: rgba(255, 255, 255, 0.08);
            --radius-sm: 12px;
            --radius-md: 20px;
            --radius-lg: 32px;
            --transition: all 0.3s cubic-bezier(0.16, 1, 0.3, 1);
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            font-family: 'Cairo', system-ui, -apple-system, sans-serif;
            -webkit-tap-highlight-color: transparent;
        }

        body {
            background-color: var(--bg);
            color: var(--text-main);
            line-height: 1.65;
            overflow-x: hidden;
            background-image: 
                radial-gradient(circle at 15% 15%, rgba(15, 67, 40, 0.45) 0%, transparent 45%),
                radial-gradient(circle at 85% 80%, rgba(212, 175, 55, 0.15) 0%, transparent 50%),
                radial-gradient(circle at 50% 50%, rgba(11, 51, 30, 0.3) 0%, transparent 60%);
            background-attachment: fixed;
        }

        a {
            color: inherit;
            text-decoration: none;
        }

        /* Islamic Pattern Decorative Background */
        .islamic-pattern-bg {
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            opacity: 0.035;
            pointer-events: none;
            background-image: url("data:image/svg+xml,%3Csvg width='80' height='80' viewBox='0 0 80 80' xmlns='http://www.w3.org/2000/svg'%3E%3Cpath d='M40 0L47.07 16.57 63.64 9.5 56.57 26.07 73.14 33.14 56.57 40.21 63.64 56.78 47.07 49.71 40 66.28 32.93 49.71 16.36 56.78 23.43 40.21 6.86 33.14 23.43 26.07 16.36 9.5 32.93 16.57z' fill='%23D4AF37' fill-rule='evenodd'/%3E%3C/svg%3E");
            z-index: 0;
        }

        /* Container */
        .container {
            width: 100%;
            max-width: 1200px;
            margin: 0 auto;
            padding: 0 24px;
            position: relative;
            z-index: 1;
        }

        /* Header / Navbar */
        header {
            position: sticky;
            top: 0;
            z-index: 100;
            backdrop-filter: blur(16px);
            -webkit-backdrop-filter: blur(16px);
            background: rgba(8, 16, 12, 0.82);
            border-bottom: 1px solid var(--border-subtle);
            padding: 16px 0;
            transition: var(--transition);
        }

        .nav-content {
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .brand {
            display: flex;
            align-items: center;
            gap: 14px;
        }

        .brand-logo {
            width: 48px;
            height: 48px;
            border-radius: 50%;
            background: #fff;
            padding: 3px;
            box-shadow: 0 4px 16px rgba(212, 175, 55, 0.25);
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .brand-logo img {
            width: 100%;
            height: 100%;
            object-fit: contain;
            border-radius: 50%;
        }

        .brand-text h1 {
            font-size: 24px;
            font-weight: 900;
            color: #fff;
            letter-spacing: -0.5px;
            line-height: 1.1;
        }

        .brand-text span {
            font-size: 11.5px;
            color: var(--accent);
            font-weight: 600;
        }

        .nav-links {
            display: flex;
            align-items: center;
            gap: 28px;
        }

        .nav-link {
            font-size: 14.5px;
            font-weight: 600;
            color: var(--text-muted);
            transition: var(--transition);
        }

        .nav-link:hover {
            color: var(--accent-light);
        }

        .nav-cta {
            background: linear-gradient(135deg, var(--accent) 0%, #B8860B 100%);
            color: #0A140F;
            font-weight: 800;
            font-size: 14px;
            padding: 10px 22px;
            border-radius: 30px;
            box-shadow: 0 4px 14px rgba(212, 175, 55, 0.35);
            transition: var(--transition);
            display: inline-flex;
            align-items: center;
            gap: 8px;
        }

        .nav-cta:hover {
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(212, 175, 55, 0.5);
            background: #F3E5AB;
        }

        /* Hero Section */
        .hero {
            padding: 80px 0 60px;
            display: grid;
            grid-template-columns: 1.15fr 0.85fr;
            gap: 48px;
            align-items: center;
        }

        .hero-badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            background: rgba(212, 175, 55, 0.12);
            border: 1px solid rgba(212, 175, 55, 0.3);
            padding: 6px 16px;
            border-radius: 30px;
            font-size: 13px;
            font-weight: 700;
            color: var(--accent);
            margin-bottom: 20px;
        }

        .hero-title {
            font-size: 46px;
            font-weight: 900;
            line-height: 1.25;
            margin-bottom: 20px;
            color: #FFFFFF;
        }

        .hero-title .highlight {
            background: linear-gradient(135deg, #FFFFFF 30%, var(--accent-light) 70%, var(--accent) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
        }

        .hero-desc {
            font-size: 17px;
            color: var(--text-muted);
            line-height: 1.8;
            margin-bottom: 34px;
            max-width: 580px;
        }

        .hero-ctas {
            display: flex;
            flex-wrap: wrap;
            gap: 14px;
            margin-bottom: 34px;
        }

        .store-btn {
            display: inline-flex;
            align-items: center;
            gap: 12px;
            padding: 12px 22px;
            background: var(--surface-card);
            border: 1px solid var(--border);
            border-radius: var(--radius-sm);
            transition: var(--transition);
            box-shadow: 0 4px 18px rgba(0,0,0,0.25);
        }

        .store-btn:hover {
            transform: translateY(-3px);
            background: var(--surface-hover);
            border-color: var(--accent);
            box-shadow: 0 8px 24px rgba(212, 175, 55, 0.2);
        }

        .store-btn svg {
            width: 28px;
            height: 28px;
            fill: currentColor;
            flex-shrink: 0;
        }

        .store-btn-text {
            text-align: right;
            display: flex;
            flex-direction: column;
        }

        .store-btn-text .sub {
            font-size: 10px;
            color: var(--text-muted);
            font-weight: 500;
        }

        .store-btn-text .main {
            font-size: 14.5px;
            font-weight: 800;
            color: #fff;
        }

        .direct-apk-btn {
            display: inline-flex;
            align-items: center;
            gap: 10px;
            padding: 12px 20px;
            background: rgba(212, 175, 55, 0.1);
            border: 1px dashed var(--accent);
            border-radius: var(--radius-sm);
            color: var(--accent-light);
            font-weight: 700;
            font-size: 13.5px;
            transition: var(--transition);
        }

        .direct-apk-btn:hover {
            background: rgba(212, 175, 55, 0.2);
            color: #fff;
        }

        .hero-badges-row {
            display: flex;
            align-items: center;
            gap: 20px;
            padding-top: 14px;
            border-top: 1px solid var(--border-subtle);
            font-size: 12.5px;
            color: var(--text-muted);
        }

        .hero-badges-row span {
            display: flex;
            align-items: center;
            gap: 6px;
        }

        .hero-badges-row svg {
            color: var(--accent);
        }

        /* Phone Mockup Frame */
        .mockup-container {
            display: flex;
            justify-content: center;
            align-items: center;
            position: relative;
        }

        .mockup-glow {
            position: absolute;
            width: 320px;
            height: 520px;
            background: radial-gradient(circle, rgba(212, 175, 55, 0.22) 0%, rgba(15, 67, 40, 0.35) 50%, transparent 70%);
            border-radius: 50%;
            filter: blur(40px);
            z-index: 0;
            pointer-events: none;
        }

        .phone-frame {
            position: relative;
            z-index: 1;
            width: 310px;
            height: 620px;
            background: #0D1611;
            border-radius: 46px;
            border: 10px solid #1A2E23;
            box-shadow: 
                0 25px 60px rgba(0, 0, 0, 0.7),
                0 0 0 1px rgba(212, 175, 55, 0.3),
                inset 0 0 12px rgba(0, 0, 0, 0.8);
            overflow: hidden;
            display: flex;
            flex-direction: column;
        }

        .phone-notch {
            width: 110px;
            height: 22px;
            background: #1A2E23;
            margin: 0 auto;
            border-bottom-left-radius: 14px;
            border-bottom-right-radius: 14px;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
        }

        .phone-notch .camera {
            width: 9px;
            height: 9px;
            background: #0A140F;
            border-radius: 50%;
        }

        .phone-screen {
            flex: 1;
            padding: 16px 14px;
            overflow-y: auto;
            display: flex;
            flex-direction: column;
            gap: 12px;
            background: #0B1711;
        }

        .screen-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding-bottom: 4px;
        }

        .screen-user {
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .screen-avatar {
            width: 32px;
            height: 32px;
            border-radius: 50%;
            background: var(--primary);
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 14px;
            color: #fff;
            border: 1px solid var(--accent);
        }

        .screen-khatmah-card {
            background: linear-gradient(135deg, #103822 0%, #0A2416 100%);
            border: 1px solid var(--border);
            border-radius: 18px;
            padding: 14px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .khatmah-info h4 {
            font-size: 13.5px;
            font-weight: 800;
            color: #fff;
        }

        .khatmah-info p {
            font-size: 11px;
            color: var(--accent-light);
        }

        .khatmah-progress-circle {
            width: 52px;
            height: 52px;
            border-radius: 50%;
            background: conic-gradient(var(--accent) 72%, rgba(255,255,255,0.1) 0%);
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 5px;
        }

        .khatmah-inner-circle {
            width: 100%;
            height: 100%;
            border-radius: 50%;
            background: #0B1711;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 11px;
            font-weight: 800;
            color: var(--accent);
        }

        .screen-protection-banner {
            background: rgba(212, 175, 55, 0.12);
            border: 1px solid var(--accent);
            border-radius: 14px;
            padding: 10px 12px;
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .screen-wird-item {
            background: #13241B;
            border: 1px solid rgba(255,255,255,0.06);
            border-radius: 14px;
            padding: 10px 12px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .screen-wird-check {
            width: 22px;
            height: 22px;
            border-radius: 50%;
            background: #175435;
            color: #fff;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 12px;
        }

        /* Features Section */
        .features-section {
            padding: 80px 0;
            border-top: 1px solid var(--border-subtle);
        }

        .section-header {
            text-align: center;
            max-width: 680px;
            margin: 0 auto 56px;
        }

        .section-tag {
            font-size: 12px;
            font-weight: 800;
            color: var(--accent);
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-bottom: 12px;
            display: block;
        }

        .section-title {
            font-size: 36px;
            font-weight: 900;
            color: #fff;
            margin-bottom: 16px;
            line-height: 1.3;
        }

        .section-subtitle {
            font-size: 16px;
            color: var(--text-muted);
        }

        .features-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 24px;
        }

        .feature-card {
            background: var(--surface-card);
            border: 1px solid var(--border-subtle);
            border-radius: var(--radius-md);
            padding: 32px 26px;
            transition: var(--transition);
            display: flex;
            flex-direction: column;
            position: relative;
            overflow: hidden;
        }

        .feature-card:hover {
            transform: translateY(-6px);
            border-color: var(--border);
            box-shadow: 0 16px 36px rgba(0, 0, 0, 0.4), 0 0 20px rgba(212, 175, 55, 0.12);
            background: var(--surface-hover);
        }

        .feature-icon {
            width: 58px;
            height: 58px;
            border-radius: 18px;
            background: rgba(212, 175, 55, 0.12);
            border: 1px solid rgba(212, 175, 55, 0.25);
            display: flex;
            align-items: center;
            justify-content: center;
            margin-bottom: 22px;
            color: var(--accent);
            font-size: 26px;
        }

        .feature-card h3 {
            font-size: 20px;
            font-weight: 800;
            color: #fff;
            margin-bottom: 12px;
        }

        .feature-card p {
            font-size: 14.5px;
            color: var(--text-muted);
            line-height: 1.7;
        }

        /* Hadith Banner */
        .hadith-quote-banner {
            margin: 60px 0;
            padding: 40px;
            background: linear-gradient(135deg, rgba(15, 67, 40, 0.5) 0%, rgba(19, 36, 27, 0.8) 100%);
            border: 1px solid var(--border);
            border-radius: var(--radius-lg);
            text-align: center;
            position: relative;
        }

        .hadith-arabic {
            font-family: 'Amiri', serif;
            font-size: 28px;
            font-weight: 700;
            color: var(--accent-light);
            line-height: 1.8;
            margin-bottom: 12px;
        }

        .hadith-source {
            font-size: 13.5px;
            color: var(--text-muted);
        }

        /* Security & Privacy Commitment Banner */
        .security-commitment {
            padding: 60px 0;
            background: #0A140F;
            border-top: 1px solid var(--border-subtle);
            border-bottom: 1px solid var(--border-subtle);
            margin: 60px 0;
        }

        .security-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 28px;
            text-align: center;
        }

        .security-item {
            padding: 20px;
        }

        .security-item .icon {
            font-size: 32px;
            color: var(--accent);
            margin-bottom: 14px;
        }

        .security-item h4 {
            font-size: 17px;
            font-weight: 800;
            color: #fff;
            margin-bottom: 8px;
        }

        .security-item p {
            font-size: 13.5px;
            color: var(--text-muted);
            line-height: 1.6;
        }

        /* FAQ Section */
        .faq-section {
            padding: 60px 0;
        }

        .faq-list {
            max-width: 820px;
            margin: 0 auto;
            display: flex;
            flex-direction: column;
            gap: 16px;
        }

        .faq-item {
            background: var(--surface-card);
            border: 1px solid var(--border-subtle);
            border-radius: var(--radius-sm);
            padding: 22px 26px;
            transition: var(--transition);
        }

        .faq-item:hover {
            border-color: var(--border);
        }

        .faq-item h4 {
            font-size: 17px;
            font-weight: 800;
            color: #fff;
            margin-bottom: 8px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .faq-item p {
            font-size: 14.5px;
            color: var(--text-muted);
            line-height: 1.7;
        }

        /* CTA Download Block */
        .cta-banner {
            padding: 70px 40px;
            background: linear-gradient(135deg, #103822 0%, #08100C 100%);
            border: 1px solid var(--accent);
            border-radius: var(--radius-lg);
            text-align: center;
            margin: 60px 0 80px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.5), 0 0 30px rgba(212, 175, 55, 0.15);
        }

        .cta-banner h2 {
            font-size: 36px;
            font-weight: 900;
            color: #fff;
            margin-bottom: 14px;
        }

        .cta-banner p {
            font-size: 16px;
            color: var(--text-muted);
            max-width: 580px;
            margin: 0 auto 34px;
        }

        .cta-banner .hero-ctas {
            justify-content: center;
            margin-bottom: 0;
        }

        /* Footer */
        footer {
            background: #050B08;
            border-top: 1px solid var(--border-subtle);
            padding: 50px 0 30px;
            font-size: 13.5px;
            color: var(--text-muted);
        }

        .footer-content {
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 24px;
            padding-bottom: 30px;
            border-bottom: 1px solid rgba(255,255,255,0.06);
        }

        .footer-links {
            display: flex;
            gap: 22px;
            flex-wrap: wrap;
        }

        .footer-links a:hover {
            color: var(--accent);
        }

        .footer-bottom {
            padding-top: 24px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            font-size: 12.5px;
        }

        /* Responsive */
        @media (max-width: 992px) {
            .hero {
                grid-template-columns: 1fr;
                text-align: center;
                gap: 48px;
            }
            .hero-title {
                font-size: 36px;
            }
            .hero-desc {
                margin: 0 auto 28px;
            }
            .hero-ctas {
                justify-content: center;
            }
            .hero-badges-row {
                justify-content: center;
            }
            .features-grid {
                grid-template-columns: 1fr;
            }
            .security-grid {
                grid-template-columns: 1fr;
                gap: 16px;
            }
            .nav-links {
                display: none;
            }
        }
    </style>
</head>
<body>

    <div class="islamic-pattern-bg"></div>

    <!-- Navigation Bar -->
    <header>
        <div class="container">
            <div class="nav-content">
                <a href="/" class="brand">
                    <div class="brand-logo">
                        <img src="{{ asset('images/logo.png') }}" alt="شعار تطبيق وِرد">
                    </div>
                    <div class="brand-text">
                        <h1>وِرد</h1>
                        <span>زادُك واستقامتك</span>
                    </div>
                </a>

                <nav class="nav-links">
                    <a href="#features" class="nav-link">المميزات</a>
                    <a href="#khatmah" class="nav-link">الختمة والأوراد</a>
                    <a href="#protection" class="nav-link">درع الحماية</a>
                    <a href="#faq" class="nav-link">الأسئلة الشائعة</a>
                    <a href="/privacy" class="nav-link">الخصوصية والأمان</a>
                </nav>

                <a href="#download" class="nav-cta">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"></path>
                        <polyline points="7 10 12 15 17 10"></polyline>
                        <line x1="12" y1="15" x2="12" y2="3"></line>
                    </svg>
                    تحميل التطبيق
                </a>
            </div>
        </div>
    </header>

    <!-- Main Content -->
    <main>
        <!-- Hero Section -->
        <section class="hero container">
            <div class="hero-text">
                <div class="hero-badge">
                    <span>✨</span>
                    <span>التطبيق الإسلامي المساعد الأول للثبات والاستقامة</span>
                </div>
                <h2 class="hero-title">
                    رفيقك اليومي للثبات على <span class="highlight">القرآن الكريم، الأوراد، وصون الوقت</span>
                </h2>
                <p class="hero-desc">
                    تطبيق إسلامي شامل يجمع بين الختمة الميسرة، تنظيم الأوراد اليومية، التسميع والحفظ الصوتي مع كبار القراء، ودرع حماية متقدم يقفل المشتتات والفتن وقت الصلاة والورد لترتقي بروحك كل يوم.
                </p>

                <div class="hero-ctas" id="download">
                    <!-- Google Play Store Button -->
                    <a href="#" class="store-btn">
                        <svg viewBox="0 0 24 24">
                            <path d="M3.609 1.814L13.793 12 3.61 22.186c-.368-.37-.61-.95-.61-1.686V3.5c0-.736.242-1.316.61-1.686zm11.242 11.244l2.138 2.138-11.45 6.543 9.312-8.681zm0-2.116L5.539 2.261l11.45 6.543-2.138 2.138zm1.096 1.058l2.977-1.701c.905-.517.905-1.373 0-1.89l-2.977-1.701-1.879 1.879 1.879 1.413z" fill="#4CAF50"/>
                        </svg>
                        <div class="store-btn-text">
                            <span class="sub">متاح قريباً على</span>
                            <span class="main">Google Play</span>
                        </div>
                    </a>

                    <!-- Apple App Store Button -->
                    <a href="#" class="store-btn">
                        <svg viewBox="0 0 24 24">
                            <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.37c.62-.75 1.04-1.8 0.92-2.85-.9.04-1.99.6-2.63 1.35-.57.65-1.06 1.71-.93 2.73.99.08 2.01-.48 2.64-1.23z"/>
                        </svg>
                        <div class="store-btn-text">
                            <span class="sub">متاح قريباً على</span>
                            <span class="main">App Store</span>
                        </div>
                    </a>

                    <!-- Direct Android APK -->
                    <a href="/api/v1/download-apk" class="direct-apk-btn">
                        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                            <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"></path>
                            <polyline points="7 10 12 15 17 10"></polyline>
                            <line x1="12" y1="15" x2="12" y2="3"></line>
                        </svg>
                        تحميل ملف APK مباشر
                    </a>
                </div>

                <div class="hero-badges-row">
                    <span>
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
                            <path d="M12 2L3 5v6c0 5.55 3.84 10.74 9 12 5.16-1.26 9-6.45 9-12V5l-9-3zm-2 16l-4-4 1.41-1.41L10 15.17l6.59-6.59L18 10l-8 8z"/>
                        </svg>
                        بدون إعلانات تجارية
                    </span>
                    <span>
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
                            <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-1 15h2v-6h-2v6zm0-8h2V7h-2v2z"/>
                        </svg>
                        مصحف المدينة 604 صفحة أوفلاين
                    </span>
                    <span>
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
                            <path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z"/>
                        </svg>
                        بياناتك مشفرة ومحفوظة لك وحدك
                    </span>
                </div>
            </div>

            <!-- Phone Mockup Preview -->
            <div class="mockup-container">
                <div class="mockup-glow"></div>
                <div class="phone-frame">
                    <div class="phone-notch">
                        <div class="camera"></div>
                    </div>
                    <div class="phone-screen">
                        <!-- App In-Screen Mockup Content -->
                        <div class="screen-header">
                            <div class="screen-user">
                                <div class="screen-avatar">و</div>
                                <div>
                                    <div style="font-size: 11px; font-weight: bold; color: #fff;">السلام عليكم</div>
                                    <div style="font-size: 9.5px; color: var(--text-muted);">اليوم المبارك</div>
                                </div>
                            </div>
                            <span style="font-size: 10px; background: rgba(212,175,55,0.15); color: var(--accent); padding: 3px 8px; border-radius: 12px; font-weight: bold;">
                                🕌 الفجر 05:04
                            </span>
                        </div>

                        <!-- Current Khatmah Card -->
                        <div class="screen-khatmah-card">
                            <div class="khatmah-info">
                                <h4>ختمة شهر رمضان</h4>
                                <p>ورد اليوم: من ص 142 إلى ص 162</p>
                                <span style="font-size: 9.5px; color: var(--accent); font-weight: bold; display: inline-block; margin-top: 4px;">
                                    +5 صفحات بونص مكتسبة ✨
                                </span>
                            </div>
                            <div class="khatmah-progress-circle">
                                <div class="khatmah-inner-circle">72%</div>
                            </div>
                        </div>

                        <!-- Protection Shield Banner -->
                        <div class="screen-protection-banner">
                            <div style="font-size: 20px;">🛡️</div>
                            <div>
                                <div style="font-size: 11px; font-weight: bold; color: #fff;">درع الاستقامة نشط</div>
                                <div style="font-size: 9.5px; color: var(--accent);">7 أيام ثبات • حظر الفتن مفعل</div>
                            </div>
                        </div>

                        <!-- Daily Wirds Preview List -->
                        <div style="font-size: 11px; font-weight: bold; color: var(--accent); margin-top: 4px;">
                            أوراد اليوم المقررة:
                        </div>

                        <div class="screen-wird-item">
                            <div>
                                <div style="font-size: 11px; font-weight: bold; color: #fff;">ورد القرآن الكريم</div>
                                <div style="font-size: 9.5px; color: var(--text-muted);">5 صفحات بعد صلاة الفجر</div>
                            </div>
                            <div class="screen-wird-check">✓</div>
                        </div>

                        <div class="screen-wird-item">
                            <div>
                                <div style="font-size: 11px; font-weight: bold; color: #fff;">أذكار الصباح والمساء</div>
                                <div style="font-size: 9.5px; color: var(--text-muted);">حصن المسلم كاملاً</div>
                            </div>
                            <div class="screen-wird-check">✓</div>
                        </div>

                        <div class="screen-wird-item">
                            <div>
                                <div style="font-size: 11px; font-weight: bold; color: #fff;">ورد النوم والاستيقاظ المبكر</div>
                                <div style="font-size: 9.5px; color: var(--text-muted);">10:30 م • قفل السوشيال ميديا</div>
                            </div>
                            <div style="width: 20px; height: 20px; border-radius: 50%; border: 1.5px solid var(--accent);"></div>
                        </div>
                    </div>
                </div>
            </div>
        </section>

        <!-- Hadith Quote Banner -->
        <div class="container">
            <div class="hadith-quote-banner">
                <div class="hadith-arabic">
                    « أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ »
                </div>
                <div class="hadith-source">
                    صحيح البخاري ومسلم • صُمم تطبيق «وِرد» ليعينك على دوام الطاعة بيسر وثبات
                </div>
            </div>
        </div>

        <!-- Features Grid -->
        <section class="features-section container" id="features">
            <div class="section-header">
                <span class="section-tag">مميزات لا غنى عنها لمسلم اليوم</span>
                <h2 class="section-title">صُمم ليكون زادك الروحي ودرعك الحصين في زمن المشتتات</h2>
                <p class="section-subtitle">حلول هندسية وبرمجية متقنة تضمن التزامك بالقرآن والأذكار بدون انقطاع أو تسويف.</p>
            </div>

            <div class="features-grid">
                <!-- Feature 1 -->
                <div class="feature-card" id="khatmah">
                    <div class="feature-icon">📖</div>
                    <h3>الختمة القرآنية الميسرة</h3>
                    <p>حدد مدة الختمة (شهر، شهرين، أو سنة)، ويحسب التطبيق مقدارك اليومي بالصفحات بدقة، مع تتبع البونص وإمكانية القراءة من المصحف الخاص مع إشهاد الإنجاز.</p>
                </div>

                <!-- Feature 2 -->
                <div class="feature-card">
                    <div class="feature-icon">⏰</div>
                    <h3>تنظيم ومتابعة الأوراد</h3>
                    <p>جدولة ذكية تربط أورادك بمواقيت الصلاة الخمسة أو بمواعيد ثابتة، مع منبهات تحضيرية قبل الموعد تمنع التسويف والنسيان.</p>
                </div>

                <!-- Feature 3 -->
                <div class="feature-card" id="protection">
                    <div class="feature-icon">🛡️</div>
                    <h3>درع الحماية وحارس الوقت</h3>
                    <p>حظر ذكي للمواقع والتطبيقات الإباحية والمشتتات، وقفل السوشيال ميديا أثناء الصلاة والورد، مع رسائل تذكير عائمة بالاستعاذة والاستغفار عند فتح الهاتف.</p>
                </div>

                <!-- Feature 4 -->
                <div class="feature-card">
                    <div class="feature-icon">🎙️</div>
                    <h3>الحفظ المتقن بالتكرار الصوتي</h3>
                    <p>اختر السورة والآيات، واستمع للشيخ المنشاوي بتكرار محدد وفواصل صمت للمحاكاة، مع نظام تسميع صوتي ذكي يتابع كلماتك دون الحاجة لمصحف ورقي.</p>
                </div>

                <!-- Feature 5 -->
                <div class="feature-card">
                    <div class="feature-icon">⚖️</div>
                    <h3>محاسبة النفس الليلية</h3>
                    <p>ميزان يومي سريع قبل النوم لمتابعة الصلوات في وقتها، الأوراد، الأذكار، غض البصر، وصلاة الوتر؛ لمراقبة مسار استقامتك أسبوعياً وشهرياً.</p>
                </div>

                <!-- Feature 6 -->
                <div class="feature-card">
                    <div class="feature-icon">⚡</div>
                    <h3>مصحف المدينة الكامل أوفلاين</h3>
                    <p>604 صفحات بجودة عالية مصورة بدقة، مع التفسير الميسر لكل آية، وبحث قرآني فوري سريع يعمل 100% بدون اتصال بالإنترنت.</p>
                </div>
            </div>
        </section>

        <!-- Security & Privacy Commitment -->
        <section class="security-commitment">
            <div class="container">
                <div class="security-grid">
                    <div class="security-item">
                        <div class="icon">🔒</div>
                        <h4>تشفير كامل للبيانات</h4>
                        <p>بياناتك الشخصية وتوكنات الدخول مشفرة بالكامل على جهازك عبر مستودع التشفير الآمن (Keystore / Keychain).</p>
                    </div>
                    <div class="security-item">
                        <div class="icon">🚫</div>
                        <h4>صفر إعلانات وتتبع</h4>
                        <p>التطبيق وقْفٌ لوجه الله تعالى؛ لا يحتوي على أي شبكات إعلانية أو أدوات تتبع تجارية لخصوصيتك.</p>
                    </div>
                    <div class="security-item">
                        <div class="icon">🗑️</div>
                        <h4>حق الحذف الكامل للبيانات</h4>
                        <p>يمكنك بضغطة زر واحدة من داخل التطبيق أو من موقعنا حذف كافة بياناتك وسجلاتك نهائياً من الخوادم.</p>
                    </div>
                </div>
            </div>
        </section>

        <!-- FAQ Section -->
        <section class="faq-section container" id="faq">
            <div class="section-header">
                <span class="section-tag">الأسئلة الشائعة</span>
                <h2 class="section-title">كل ما تريد معرفته عن تطبيق «وِرد»</h2>
            </div>

            <div class="faq-list">
                <div class="faq-item">
                    <h4>هل تطبيق «وِرد» مجاني؟</h4>
                    <p>نعم، التطبيق مجاني 100% بكافة ميزاته، وخالٍ تماماً من أي إعلانات مزعجة؛ نسأل الله القبول والإخلاص.</p>
                </div>
                <div class="faq-item">
                    <h4>هل يعمل التطبيق عند انقطاع الإنترنت؟</h4>
                    <p>نعم بالكامل! المصحف الشريف، متابعة الأوراد، درع الحماية، المنبهات، وتسميع الحفظ تعمل بدون نت، وعند عودة الإنترنت تتم المزامنة تلقائياً في الخلفية.</p>
                </div>
                <div class="faq-item">
                    <h4>كيف يحميني «درع الحماية» من الفتن؟</h4>
                    <p>يستخدم التطبيق فلاتر عائلية مشفرة وحظر التطبيقات المشتتة وقت الصلاة والورد، مع إظهار أذكار واستعاذات صوتية للتذكير بالله والتراجع فوراً.</p>
                </div>
                <div class="faq-item">
                    <h4>هل يدعم التطبيق القراءة من مصحفي الورقي في المسجد؟</h4>
                    <p>نعم بالتأكيد! يمكنك اختيار «القراءة من مصحفي الخاص»، وعند إتمام الورد يطلب منك التطبيق تأكيد الصفحات وإشهاد القراءة لتسجيل الإنجاز في الختمة.</p>
                </div>
            </div>
        </section>

        <!-- Bottom Download CTA -->
        <div class="container">
            <div class="cta-banner">
                <h2>ابدأ رحلتك المباركة اليوم</h2>
                <p>اجعل للقرآن والذكر مكاناً ثابتاً في يومك، واحمِ وقتك وتركيزك من ضياع السوشيال ميديا.</p>
                <div class="hero-ctas">
                    <a href="#" class="store-btn">
                        <svg viewBox="0 0 24 24" width="26" height="26">
                            <path d="M3.609 1.814L13.793 12 3.61 22.186c-.368-.37-.61-.95-.61-1.686V3.5c0-.736.242-1.316.61-1.686zm11.242 11.244l2.138 2.138-11.45 6.543 9.312-8.681zm0-2.116L5.539 2.261l11.45 6.543-2.138 2.138zm1.096 1.058l2.977-1.701c.905-.517.905-1.373 0-1.89l-2.977-1.701-1.879 1.879 1.879 1.413z" fill="#4CAF50"/>
                        </svg>
                        <div class="store-btn-text">
                            <span class="sub">تحميل للأندرويد</span>
                            <span class="main">Google Play</span>
                        </div>
                    </a>
                    <a href="#" class="store-btn">
                        <svg viewBox="0 0 24 24" width="26" height="26">
                            <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.37c.62-.75 1.04-1.8 0.92-2.85-.9.04-1.99.6-2.63 1.35-.57.65-1.06 1.71-.93 2.73.99.08 2.01-.48 2.64-1.23z" fill="currentColor"/>
                        </svg>
                        <div class="store-btn-text">
                            <span class="sub">تحميل للآيفون</span>
                            <span class="main">App Store</span>
                        </div>
                    </a>
                </div>
            </div>
        </div>
    </main>

    <!-- Footer -->
    <footer>
        <div class="container">
            <div class="footer-content">
                <div class="brand">
                    <div class="brand-logo" style="width: 40px; height: 40px;">
                        <img src="{{ asset('images/logo.png') }}" alt="شعار وِرد">
                    </div>
                    <div>
                        <div style="font-size: 18px; font-weight: 800; color: #fff;">تطبيق وِرد</div>
                        <div style="font-size: 11px; color: var(--accent);">زادُك واستقامتك في زمن المشتتات</div>
                    </div>
                </div>

                <div class="footer-links">
                    <a href="/privacy">سياسة الخصوصية</a>
                    <a href="/terms">شروط الاستخدام</a>
                    <a href="/delete-account">طلب حذف الحساب والبيانات</a>
                    <a href="mailto:support@ordrna.com">الدعم الفني</a>
                </div>
            </div>

            <div class="footer-bottom">
                <div>
                    جميع الحقوق محفوظة © {{ date('Y') }} تطبيق وِرد (Wird App).
                </div>
                <div style="color: var(--accent);">
                    نطاق الاستضافة الرسمي: wird.ordrna.com
                </div>
            </div>
        </div>
    </footer>

</body>
</html>
