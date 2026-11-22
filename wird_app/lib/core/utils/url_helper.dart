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

    // Ensure scheme is present
    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      cleanUrl = 'https://$cleanUrl';
    }

    final uri = Uri.tryParse(cleanUrl);
    if (uri == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('الرابط غير صحيح، يرجى التأكد من كتابته بشكل سليم'),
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
