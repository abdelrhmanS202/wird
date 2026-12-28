import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/protection/data/datasources/protection_native_data_source.dart';
import 'permission_manager_service.dart';

/// Descriptor for a single system permission.
///
/// NOTE FOR AI AGENTS & DEVELOPERS:
/// To add a new permission to the entire app, simply append an [AppPermissionDescriptor]
/// to [AppPermissionsRegistry.allPermissions]. The permissions drawer/sheet will
/// automatically render and manage it without requiring any UI changes.
class AppPermissionDescriptor {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final bool isCritical;
  final Future<bool> Function() checkGranted;
  final Future<void> Function() requestPermission;

  const AppPermissionDescriptor({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.isCritical,
    required this.checkGranted,
    required this.requestPermission,
  });
}

class AppPermissionsRegistry {
  static final ProtectionNativeDataSource _protectionNative = ProtectionNativeDataSourceImpl();

  /// Central source of truth for all required and optional app permissions.
  static final List<AppPermissionDescriptor> allPermissions = [
    // 1. Location
    AppPermissionDescriptor(
      id: 'location',
      title: 'الموقع الجغرافي',
      description: 'حساب مواقيت الصلاة الدقيقة والأذان لمدينتك واتجاه القبلة',
      icon: Icons.location_on_rounded,
      iconColor: const Color(0xFF00897B),
      isCritical: true,
      checkGranted: () async {
        try {
          final loc = await Geolocator.checkPermission();
          return loc == LocationPermission.always || loc == LocationPermission.whileInUse;
        } catch (_) {
          return false;
        }
      },
      requestPermission: () async {
        await PermissionManagerService.instance.requestLocationPermission();
      },
    ),

    // 2. Notifications & Exact Alarms
    AppPermissionDescriptor(
      id: 'notifications',
      title: 'الإشعارات والمنبه الدقيق',
      description: 'رنين منبه الورد والأذان بالصوت والاهتزاز حتى والشاشة مقفلة',
      icon: Icons.notifications_active_rounded,
      iconColor: const Color(0xFFE65100),
      isCritical: true,
      checkGranted: () async {
        if (!kIsWeb && Platform.isAndroid) {
          try {
            final notif = FlutterLocalNotificationsPlugin()
                .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
            final enabled = await notif?.areNotificationsEnabled() ?? false;
            final exact = await notif?.canScheduleExactNotifications() ?? false;
            return enabled && exact;
          } catch (_) {
            return false;
          }
        }
        if (!kIsWeb && Platform.isIOS) {
          try {
            final ios = FlutterLocalNotificationsPlugin()
                .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
            final perms = await ios?.checkPermissions();
            return perms?.isEnabled ?? false;
          } catch (_) {
            return false;
          }
        }
        return false;
      },
      requestPermission: () async {
        await PermissionManagerService.instance.requestNotificationPermission();
      },
    ),

    // 3. Local VPN Service (Safe Browsing & Malware DNS Shield)
    AppPermissionDescriptor(
      id: 'vpn',
      title: 'خدمة درع التصفح الآمن (VPN محلي)',
      description: 'حجب المواقع الضارة والمحتوى غير اللائق عبر خوادم DNS العائلية والآمنة محلياً على جهازك',
      icon: Icons.vpn_lock_rounded,
      iconColor: const Color(0xFF10B981),
      isCritical: true,
      checkGranted: () async {
        try {
          final res = await _protectionNative.checkPermissions();
          return res['vpnPrepared'] == true;
        } catch (_) {
          return false;
        }
      },
      requestPermission: () async {
        await _protectionNative.requestVpnPermission();
      },
    ),

    // 4. Accessibility Service (App Blocker & Search Words Filter)
    AppPermissionDescriptor(
      id: 'accessibility',
      title: 'إمكانية الوصول (Accessibility)',
      description: 'حظر التطبيقات المشتتة فور فتحها ورصد محركات البحث لمنع المحتوى السيئ',
      icon: Icons.accessibility_new_rounded,
      iconColor: const Color(0xFF1E88E5),
      isCritical: true,
      checkGranted: () async {
        try {
          final res = await _protectionNative.checkPermissions();
          return res['accessibility'] == true;
        } catch (_) {
          return false;
        }
      },
      requestPermission: () async {
        await _protectionNative.openAccessibilitySettings();
      },
    ),

    // 5. Usage Access (Social Media Guardian)
    AppPermissionDescriptor(
      id: 'usage_stats',
      title: 'مراقبة التطبيقات وحارس الوقت',
      description: 'معرفة وقت استخدام السوشيال ميديا لإرسال التنبيه الفوري ومنع التشتت',
      icon: Icons.hourglass_top_rounded,
      iconColor: const Color(0xFF7B1FA2),
      isCritical: false,
      checkGranted: () async {
        final status = await PermissionManagerService.instance.checkAllPermissions();
        return status.usageStatsGranted;
      },
      requestPermission: () async {
        await PermissionManagerService.instance.requestUsageStatsPermission();
      },
    ),

    // 6. Draw Over Other Apps (Overlay Alert)
    AppPermissionDescriptor(
      id: 'overlay',
      title: 'الظهور فوق التطبيقات',
      description: 'إظهار رسالة التذكير العائمة فور فتح السوشيال ميديا للتنبيه بالذكر والورد',
      icon: Icons.layers_rounded,
      iconColor: const Color(0xFFC2185B),
      isCritical: false,
      checkGranted: () async {
        final status = await PermissionManagerService.instance.checkAllPermissions();
        return status.overlayGranted;
      },
      requestPermission: () async {
        await PermissionManagerService.instance.requestOverlayPermission();
      },
    ),

    // 7. Battery Optimization Exemption
    AppPermissionDescriptor(
      id: 'battery',
      title: 'استثناء موفر البطارية',
      description: 'ضمان دقة منبه الورد والأذان وعدم كتمهما أو إيقافهما في الخلفية من النظام',
      icon: Icons.battery_charging_full_rounded,
      iconColor: const Color(0xFF0288D1),
      isCritical: false,
      checkGranted: () async {
        final status = await PermissionManagerService.instance.checkAllPermissions();
        return status.batteryOptimizationIgnored;
      },
      requestPermission: () async {
        await PermissionManagerService.instance.requestBatteryOptimizationPermission();
      },
    ),

    // 8. Microphone (Istiatha & Dhikr voice recognition)
    AppPermissionDescriptor(
      id: 'microphone',
      title: 'التحقق الصوتي من الاستعاذة',
      description: 'التحقق من نطق الاستعاذة والاستغفار عند فتح التطبيقات المحظورة دون تخزين أي تسجيل',
      icon: Icons.mic_none_rounded,
      iconColor: const Color(0xFF43A047),
      isCritical: false,
      checkGranted: () async {
        try {
          final res = await _protectionNative.checkPermissions();
          return res['microphone'] == true;
        } catch (_) {
          return false;
        }
      },
      requestPermission: () async {
        await _protectionNative.requestMicrophonePermission();
      },
    ),
  ];

  static const Set<String> _androidOnlyIds = {
    'vpn',
    'accessibility',
    'usage_stats',
    'overlay',
    'battery',
  };

  /// Checks if all critical permissions for the current platform have been granted.
  static Future<bool> areCriticalPermissionsGranted() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return true;
    }
    for (final p in allPermissions.where((p) => p.isCritical)) {
      if (!Platform.isAndroid && _androidOnlyIds.contains(p.id)) {
        continue;
      }
      final granted = await p.checkGranted();
      if (!granted) return false;
    }
    return true;
  }

  /// Checks if all permissions (critical + optional) for the current platform have been granted.
  static Future<bool> areAllPermissionsGranted() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return true;
    }
    for (final p in allPermissions) {
      if (!Platform.isAndroid && _androidOnlyIds.contains(p.id)) {
        continue;
      }
      final granted = await p.checkGranted();
      if (!granted) return false;
    }
    return true;
  }

  /// Checks onboarding first launch flag
  static const String _keyFirstLaunch = 'wird_permissions_drawer_shown';

  static Future<bool> shouldShowPermissionsDrawer() async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyShown = prefs.getBool(_keyFirstLaunch) ?? false;
    if (!alreadyShown) return true;
    final criticalGranted = await areCriticalPermissionsGranted();
    return !criticalGranted;
  }

  static Future<void> markPermissionsDrawerShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyFirstLaunch, true);
  }
}
