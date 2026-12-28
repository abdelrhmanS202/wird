import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class UrlHelper {
  /// Robust URL launcher that handles missing schemes, YouTube app intents,
  /// and browser fallbacks gracefully.
  static Future<bool> launchMediaUrl(BuildContext context, String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لم يتم إدخال رابط صالح لهذا الورد'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return false;
    }

    String cleanUrl = rawUrl.trim();

    // Ensure scheme is present; only allow https links
    if (!cleanUrl.contains('://')) {
      cleanUrl = 'https://$cleanUrl';
    }

    final uri = Uri.tryParse(cleanUrl);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority || uri.host.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('الرابط غير صالح أو غير آمن، يجب أن يكون رابط HTTPS صحيحاً'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }

    // 1. Try launching in external application (e.g. YouTube app or preferred browser)
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) return true;
    } catch (_) {}

    // 2. Fallback to platform default
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (launched) return true;
    } catch (_) {}

    // 3. Fallback to in-app browser view
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (launched) return true;
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر فتح الرابط، تأكد من اتصال الإنترنت أو صحة الرابط'),
          backgroundColor: Colors.red,
        ),
      );
    }

    return false;
  }
}
