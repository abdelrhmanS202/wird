# مشروع تطبيق «وِرد» (Wird App & Backend)

مشروع إسلامي متكامل لمتابعة الأوراد اليومية، تلاوة القرآن وتسميعه بالصوت لحظياً، درع الحماية والمقاطعة، وإدارة الختمات وقراءة كتب الحديث الشريف.

---

## 📁 هيكلية المشروع (Project Architecture)

المستودع مقسم إلى جزأين رئيسيين:

1. **`wird_app/`**: تطبيق الهاتف الذكي (Flutter - Android / iOS / Web / Desktop)
   - دعم التسميع القرآني المباشر كلمة بكلمة والتصحيح الصوتي اللحظي عبر STT والتعرف الصوتي على الكلمات.
   - مزامنة الأوراد والختمات وسجلات الإنجاز مع خادم الـ API.
   - ميزة درع الحماية والمقاطعة (Accessibility Service & VPN / Alarm Manager على أندرويد).
   - وضع العمل دون اتصال بالإنترنت (Offline-First) مع مزامنة تلقائية عند عودة الاتصال.

2. **`wird_backend/`**: واجهة برمجة التطبيقات واللوحة الخلفية (Laravel 11 API)
   - توثيق آمن وتوليد التوكنات عبر Laravel Sanctum.
   - إدارة كاملة للأوراد والختمات والحفظ وجداول المحاسبة اليومية.
   - مسارات مزامنة مجمعة (`/api/sync`) مع منع التكرار وإدارة التنازع.
   - فحوصات واختبارات مؤتمتة كاملة (Feature & Unit Tests).

---

## 🚀 تعليمات التشغيل (Getting Started)

### 1. تشغيل الباك إند (Laravel Backend)

```bash
cd wird_backend

# تثبيت الحزم
composer install

# إعداد ملف البيئة
cp .env.example .env
php artisan key:generate

# تشغيل التهجير وقاعدة البيانات
php artisan migrate

# تشغيل خادم التطوير
php artisan serve
```

### 2. تشغيل تطبيق فلاتر (Flutter App)

```bash
cd wird_app

# تحميل الحزم والمكتبات
flutter pub get

# تشغيل التطبيق على محاكي أو جهاز حقيقي
flutter run
```

---

## 🧪 تشغيل الاختبارات (Running Tests)

- **اختبارات الباك إند:**
  ```bash
  cd wird_backend
  php artisan test
  ```

- **اختبارات تطبيق فلاتر:**
  ```bash
  cd wird_app
  flutter test
  flutter analyze
  ```
