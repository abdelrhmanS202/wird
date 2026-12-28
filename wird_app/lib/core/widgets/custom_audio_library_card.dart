import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../network/api_consumer.dart';
import '../services/custom_audio_library_service.dart';
import '../theme/app_colors.dart';

/// Reusable filled card (no outlines) for uploading a custom audio file
/// and re-selecting from previously uploaded files.
class CustomAudioLibraryCard extends StatefulWidget {
  final String category; // dhikr, wird, azan, fajr_azan, pre, fajr_pre
  final String? selectedPath;
  final ValueChanged<CustomAudioItem> onSelected;
  final ApiConsumer? apiConsumer;

  const CustomAudioLibraryCard({
    super.key,
    required this.category,
    required this.selectedPath,
    required this.onSelected,
    this.apiConsumer,
  });

  @override
  State<CustomAudioLibraryCard> createState() => _CustomAudioLibraryCardState();
}

class _CustomAudioLibraryCardState extends State<CustomAudioLibraryCard> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  List<CustomAudioItem> _items = [];
  String? _playingId;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _load();
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await CustomAudioLibraryService.instance.getAll(category: widget.category);
    if (mounted) setState(() => _items = list);
  }

  Future<void> _pickAndUpload() async {
    setState(() => _isUploading = true);
    try {
      final item = await CustomAudioLibraryService.instance.pickAndSaveAudio(
        category: widget.category,
        apiConsumer: widget.apiConsumer,
      );
      if (!mounted) return;
      if (item != null) {
        await _load();
        widget.onSelected(item);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حفظ الصوت "${item.name}" في مكتبتك ✓'),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _togglePlay(CustomAudioItem item) async {
    if (_playingId == item.id) {
      try {
        await _player.stop();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _playingId = null);
      return;
    }
    try {
      await _player.stop();
      await _player.play(DeviceFileSource(item.localPath));
      if (!mounted) return;
      setState(() => _playingId = item.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _playingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تشغيل الملف الصوتي، قد يكون تم حذفه أو نقله'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final itemBg = isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _pickAndUpload,
          icon: _isUploading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.upload_file_rounded, size: 18),
          label: Text(
            _isUploading ? 'جاري الرفع والحفظ...' : 'رفع ملف صوتي من الجهاز',
            style: GoogleFonts.rubik(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        if (_items.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'الأصوات المرفوعة مسبقاً (${_items.length})',
            style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          ..._items.map((item) {
            final isSelected = widget.selectedPath == item.localPath;
            final isPlaying = _playingId == item.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.14) : itemBg,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => widget.onSelected(item),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.audiotrack_rounded,
                          color: isSelected ? AppColors.primary : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.rubik(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isPlaying ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                            color: isPlaying ? AppColors.error : AppColors.primary,
                            size: 24,
                          ),
                          onPressed: () => _togglePlay(item),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey, size: 20),
                          onPressed: () async {
                            await CustomAudioLibraryService.instance.deleteItem(
                              item.id,
                              apiConsumer: widget.apiConsumer,
                            );
                            await _load();
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
