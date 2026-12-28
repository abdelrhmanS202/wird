import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../di/injection_container.dart' as di;
import '../network/api_consumer.dart';
import 'permission_manager_service.dart';

class CustomAudioItem {
  final String id;
  final String category; // azan, fajr_azan, pre, fajr_pre, dhikr, wird, general
  final String name;
  final String localPath;
  final String? remoteUrl;
  final int? backendId;
  final DateTime createdAt;

  const CustomAudioItem({
    required this.id,
    required this.category,
    required this.name,
    required this.localPath,
    this.remoteUrl,
    this.backendId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'name': name,
        'localPath': localPath,
        'remoteUrl': remoteUrl,
        'backendId': backendId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CustomAudioItem.fromJson(Map<String, dynamic> json) => CustomAudioItem(
        id: (json['id'] ?? '').toString(),
        category: (json['category'] ?? 'general').toString(),
        name: (json['name'] ?? 'صوت مخصص').toString(),
        localPath: (json['localPath'] ?? '').toString(),
        remoteUrl: json['remoteUrl'] as String?,
        backendId: json['backendId'] as int?,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// Manages a persistent library of user-uploaded audio files across all reminder types
/// (Adhan, Fajr, Pre-prayer, General Dhikr, Wird) so previously uploaded files stay reusable.
class CustomAudioLibraryService {
  CustomAudioLibraryService._();
  static final CustomAudioLibraryService instance = CustomAudioLibraryService._();

  static const String _prefsKey = 'custom_audio_library_v1';

  Future<List<CustomAudioItem>> getAll({String? category}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(CustomAudioItem.fromJson)
          .where((item) => item.localPath.isNotEmpty || (item.remoteUrl?.isNotEmpty ?? false))
          .toList();

      if (category != null) {
        return items.where((e) => e.category == category).toList();
      }
      return items;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<CustomAudioItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  /// Picks an audio file via native picker, copies it to a unique persistent file,
  /// saves it in the local library, and optionally uploads it to the backend.
  Future<CustomAudioItem?> pickAndSaveAudio({
    required String category,
    ApiConsumer? apiConsumer,
  }) async {
    final picked = await PermissionManagerService.instance.pickCustomAudioFile(category);
    if (picked == null) return null;

    final sourcePath = picked['path'] ?? '';
    final name = picked['name'] ?? 'صوت مخصص';
    if (sourcePath.isEmpty) return null;

    const allowedExts = {'mp3', 'm4a', 'wav', 'ogg', 'oga', 'aac'};
    const maxAudioBytes = 15 * 1024 * 1024; // 15 MB (aligned with backend)

    String persistedPath = sourcePath;
    if (!kIsWeb) {
      try {
        final srcFile = File(sourcePath);
        if (!await srcFile.exists()) return null;
        if (await srcFile.length() > maxAudioBytes) return null;

        final supportDir = await getApplicationSupportDirectory();
        final libDir = Directory('${supportDir.path}/custom_audio_library');
        if (!await libDir.exists()) {
          await libDir.create(recursive: true);
        }
        String ext = 'mp3';
        for (final candidate in [sourcePath, name]) {
          final dot = candidate.lastIndexOf('.');
          if (dot != -1 && dot < candidate.length - 1) {
            final parsed = candidate.substring(dot + 1).toLowerCase().trim();
            if (allowedExts.contains(parsed)) {
              ext = parsed;
              break;
            }
          }
        }
        final uniqueName = '${category}_${DateTime.now().millisecondsSinceEpoch}.$ext';
        final copied = await srcFile.copy('${libDir.path}/$uniqueName');
        persistedPath = copied.path;
      } catch (_) {}
    }

    int? backendId;
    String? remoteUrl;
    final consumer = apiConsumer ?? (di.sl.isRegistered<ApiConsumer>() ? di.sl<ApiConsumer>() : null);
    if (consumer != null && consumer.hasToken) {
      try {
        final formData = FormData.fromMap({
          'category': category,
          'display_name': name,
          'audio': await MultipartFile.fromFile(persistedPath, filename: name),
        });
        final resp = await consumer.postMultipart(
          ApiEndpoints.customAudios,
          formData: formData,
        );
        final data = resp is Map ? resp['data'] : null;
        if (data is Map) {
          backendId = (data['id'] as num?)?.toInt();
          remoteUrl = data['public_url'] as String?;
        }
      } catch (_) {}
    }

    final item = CustomAudioItem(
      id: '${category}_${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      name: name,
      localPath: persistedPath,
      remoteUrl: remoteUrl,
      backendId: backendId,
      createdAt: DateTime.now(),
    );

    final existing = await getAll();
    existing.insert(0, item);
    await _saveAll(existing);
    return item;
  }

  Future<void> deleteItem(String id, {ApiConsumer? apiConsumer}) async {
    final existing = await getAll();
    final target = existing.where((e) => e.id == id).firstOrNull;
    existing.removeWhere((e) => e.id == id);
    await _saveAll(existing);

    if (target != null) {
      try {
        final f = File(target.localPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}

      final consumer = apiConsumer ?? (di.sl.isRegistered<ApiConsumer>() ? di.sl<ApiConsumer>() : null);
      if (consumer != null && consumer.hasToken && target.backendId != null) {
        try {
          await consumer.delete('${ApiEndpoints.customAudios}/${target.backendId}');
        } catch (_) {}
      }
    }
  }
}
