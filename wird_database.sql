-- ==============================================================================
-- قاعدة بيانات تطبيق «وِرد» (Wird) - مرجع مخطط الجداول (Reference Schema Only)
-- ملاحظة هامة: المصدر المعتمد لإنشاء وتحديث قاعدة البيانات هو تشغيل أوامر Laravel Migrations:
--   php artisan migrate
-- قواعد البيانات المدعومة: MySQL 8.0+ / MariaDB 10.5+ (التشفير: utf8mb4_unicode_ci)
-- ==============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";

-- ------------------------------------------------------------------------------
-- 1. جدول المستخدمين (users)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `users`;
CREATE TABLE `users` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_super_admin` tinyint(1) NOT NULL DEFAULT 0,
  `locale` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ar',
  `timezone` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Africa/Cairo',
  `theme_mode` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'system',
  `notifications_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `sound_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `remember_token` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 2. جدول رموز استعادة كلمة المرور (password_reset_tokens)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `password_reset_tokens`;
CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 3. جدول جلسات المستخدمين (sessions)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `sessions`;
CREATE TABLE `sessions` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `sessions_user_id_index` (`user_id`),
  KEY `sessions_last_activity_index` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 4. جدول التخزين المؤقت (cache)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `cache`;
CREATE TABLE `cache` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` mediumtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint(20) NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 5. جدول أقفال الكاش (cache_locks)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `cache_locks`;
CREATE TABLE `cache_locks` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint(20) NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_locks_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 6. جدول المهام بالخلفية (jobs)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `jobs`;
CREATE TABLE `jobs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` smallint(5) unsigned NOT NULL,
  `reserved_at` int(10) unsigned DEFAULT NULL,
  `available_at` int(10) unsigned NOT NULL,
  `created_at` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `jobs_queue_index` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 7. جدول دفعات المهام (job_batches)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `job_batches`;
CREATE TABLE `job_batches` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_jobs` int(11) NOT NULL,
  `pending_jobs` int(11) NOT NULL,
  `failed_jobs` int(11) NOT NULL,
  `failed_job_ids` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `options` mediumtext COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `cancelled_at` int(11) DEFAULT NULL,
  `created_at` int(11) NOT NULL,
  `finished_at` int(11) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 8. جدول المهام الفاشلة (failed_jobs)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `failed_jobs`;
CREATE TABLE `failed_jobs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 9. جدول توكنات المصادقة (personal_access_tokens)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `personal_access_tokens`;
CREATE TABLE `personal_access_tokens` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint(20) unsigned NOT NULL,
  `name` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`),
  KEY `personal_access_tokens_expires_at_index` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 10. جدول الختمات القرآنية (khatmahs)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `khatmahs`;
CREATE TABLE `khatmahs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `target_days` int(11) NOT NULL DEFAULT 30,
  `start_page` int(11) NOT NULL DEFAULT 1,
  `current_page` int(11) NOT NULL DEFAULT 1,
  `daily_target_pages` int(11) NOT NULL DEFAULT 20,
  `start_date` date NOT NULL,
  `expected_end_date` date NOT NULL,
  `is_completed` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `bonus_pages` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `khatmahs_user_id_foreign` (`user_id`),
  KEY `khatmahs_user_active_idx` (`user_id`,`is_active`),
  KEY `khatmahs_user_completed_idx` (`user_id`,`is_completed`),
  CONSTRAINT `khatmahs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 11. جدول الأوراد اليومية (wirds)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `wirds`;
CREATE TABLE `wirds` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `schedule_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'fixed_time',
  `fixed_time` time DEFAULT NULL,
  `prayer_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `offset_minutes` int(11) NOT NULL DEFAULT 0,
  `pre_alarm_minutes` int(11) NOT NULL DEFAULT 10,
  `target_units` int(11) NOT NULL DEFAULT 1,
  `unit_label` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'صفحة',
  `frequency` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'daily',
  `selected_days` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`selected_days`)),
  `duration_plan` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'lifetime',
  `media_link` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `current_page` int(11) NOT NULL DEFAULT 1,
  `pending_physical_pledge` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `wirds_user_id_foreign` (`user_id`),
  KEY `wirds_user_active_idx` (`user_id`,`is_active`),
  KEY `wirds_user_type_idx` (`user_id`,`type`),
  CONSTRAINT `wirds_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 12. جدول سجلات قراءة وإنجاز الأوراد (wird_logs)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `wird_logs`;
CREATE TABLE `wird_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `wird_id` bigint(20) unsigned DEFAULT NULL,
  `khatmah_id` bigint(20) unsigned DEFAULT NULL,
  `log_date` date NOT NULL,
  `from_page` int(11) DEFAULT NULL,
  `to_page` int(11) DEFAULT NULL,
  `actual_units` int(11) NOT NULL DEFAULT 0,
  `bonus_units` int(11) NOT NULL DEFAULT 0,
  `reading_mode` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'in_app',
  `notes` text COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `wird_logs_user_id_foreign` (`user_id`),
  KEY `wird_logs_wird_id_foreign` (`wird_id`),
  KEY `wird_logs_khatmah_id_foreign` (`khatmah_id`),
  KEY `wird_logs_user_date_idx` (`user_id`,`log_date`),
  KEY `wird_logs_wird_date_idx` (`wird_id`,`log_date`),
  KEY `wird_logs_khatmah_date_idx` (`khatmah_id`,`log_date`),
  CONSTRAINT `wird_logs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `wird_logs_wird_id_foreign` FOREIGN KEY (`wird_id`) REFERENCES `wirds` (`id`) ON DELETE SET NULL,
  CONSTRAINT `wird_logs_khatmah_id_foreign` FOREIGN KEY (`khatmah_id`) REFERENCES `khatmahs` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 13. جدول خطط الحفظ المتقن (hifz_plans)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `hifz_plans`;
CREATE TABLE `hifz_plans` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `surah_number` smallint(5) unsigned NOT NULL DEFAULT 1,
  `surah_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'الفاتحة',
  `start_ayah` smallint(5) unsigned NOT NULL DEFAULT 1,
  `end_ayah` smallint(5) unsigned NOT NULL DEFAULT 7,
  `target_repeats` smallint(5) unsigned NOT NULL DEFAULT 5,
  `completed_repeats` smallint(5) unsigned NOT NULL DEFAULT 0,
  `selected_sheikh_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'minshawy',
  `echo_pause_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `echo_pause_seconds` smallint(5) unsigned NOT NULL DEFAULT 3,
  `status` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'in_progress',
  `mastery_score` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `last_practiced_at` timestamp NULL DEFAULT NULL,
  `next_review_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `hifz_plans_user_id_foreign` (`user_id`),
  KEY `hifz_plans_user_active_idx` (`user_id`,`is_active`),
  KEY `hifz_plans_user_status_idx` (`user_id`,`status`),
  CONSTRAINT `hifz_plans_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 14. جدول جلسات التسميع والتكرار (hifz_sessions)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `hifz_sessions`;
CREATE TABLE `hifz_sessions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `hifz_plan_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `session_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'sheikh_listening',
  `repetitions_completed` smallint(5) unsigned NOT NULL DEFAULT 1,
  `duration_seconds` int(10) unsigned NOT NULL DEFAULT 0,
  `test_score` tinyint(3) unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `hifz_sessions_hifz_plan_id_foreign` (`hifz_plan_id`),
  KEY `hifz_sessions_user_id_foreign` (`user_id`),
  KEY `hifz_sessions_user_idx` (`user_id`),
  KEY `hifz_sessions_plan_idx` (`hifz_plan_id`),
  CONSTRAINT `hifz_sessions_hifz_plan_id_foreign` FOREIGN KEY (`hifz_plan_id`) REFERENCES `hifz_plans` (`id`) ON DELETE CASCADE,
  CONSTRAINT `hifz_sessions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 15. جدول إعدادات درع الحماية وحظر الفتن (protection_settings)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `protection_settings`;
CREATE TABLE `protection_settings` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `is_web_protection_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `is_app_protection_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `is_keyword_filtering_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `block_social_during_prayer` tinyint(1) NOT NULL DEFAULT 1,
  `prayer_block_duration_minutes` int(10) unsigned NOT NULL DEFAULT 30,
  `block_social_during_wird` tinyint(1) NOT NULL DEFAULT 1,
  `social_reminder_interval_minutes` int(10) unsigned NOT NULL DEFAULT 15,
  `preferred_dns_provider` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'cloudflare_family',
  `block_duration_minutes` int(10) unsigned NOT NULL DEFAULT 0,
  `temptation_apps` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`temptation_apps`)),
  `custom_websites` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_websites`)),
  `custom_keywords` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_keywords`)),
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `protection_settings_user_id_unique` (`user_id`),
  CONSTRAINT `protection_settings_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 16. جدول محاسبة النفس اليومية (daily_spiritual_audits)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `daily_spiritual_audits`;
CREATE TABLE `daily_spiritual_audits` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `audit_date` date NOT NULL,
  `prayers_completed` tinyint(1) NOT NULL DEFAULT 0,
  `wird_completed` tinyint(1) NOT NULL DEFAULT 0,
  `dhikr_completed` tinyint(1) NOT NULL DEFAULT 0,
  `gaze_completed` tinyint(1) NOT NULL DEFAULT 0,
  `witr_completed` tinyint(1) NOT NULL DEFAULT 0,
  `wird_completion_source` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_audit_date_unique` (`user_id`,`audit_date`),
  KEY `user_audit_date_idx` (`user_id`,`audit_date`),
  CONSTRAINT `daily_spiritual_audits_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 17. جدول إعدادات الأذان ومواقيت الصلاة لكل مستخدم (prayer_settings)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `prayer_settings`;
CREATE TABLE `prayer_settings` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `azan_voice` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'makkah',
  `pre_prayer_sound` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'takbeer_gentle',
  `custom_azan_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `custom_azan_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `custom_pre_sound_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `custom_pre_sound_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `azan_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `pre_alert_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `pre_alert_minutes` int(10) unsigned NOT NULL DEFAULT 15,
  `ring_on_silent` tinyint(1) NOT NULL DEFAULT 1,
  `flip_to_silence` tinyint(1) NOT NULL DEFAULT 1,
  `use_fajr_special_azan` tinyint(1) NOT NULL DEFAULT 1,
  `city` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'العاشر من رمضان',
  `country` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'مصر',
  `calculation_method` int(10) unsigned NOT NULL DEFAULT 5,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `use_gps` tinyint(1) NOT NULL DEFAULT 0,
  `full_address` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prayer_settings_user_id_unique` (`user_id`),
  CONSTRAINT `prayer_settings_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 18. جدول سجلات الهجرة (migrations)
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS `migrations`;
CREATE TABLE `migrations` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int(11) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_11_20_143230_create_personal_access_tokens_table', 1),
(5, '2026_11_20_143301_add_is_super_admin_to_users_table', 1),
(6, '2026_11_20_143302_create_khatmahs_table', 1),
(7, '2026_11_20_143303_create_wirds_table', 1),
(8, '2026_11_20_143304_create_wird_logs_table', 1),
(9, '2026_11_20_181100_add_settings_to_users_table', 1),
(10, '2026_11_21_160358_create_hifz_tables', 1),
(11, '2026_11_21_180000_add_title_to_khatmahs_table', 1),
(12, '2026_11_22_190000_create_protection_settings_table', 1),
(13, '2026_11_24_165802_add_indexes_and_active_state_to_tables', 1),
(14, '2026_11_24_193000_add_timezone_soft_deletes_and_audit_tables', 1),
(15, '2026_11_28_000001_create_prayer_settings_table', 1);

SET FOREIGN_KEY_CHECKS = 1;
COMMIT;
