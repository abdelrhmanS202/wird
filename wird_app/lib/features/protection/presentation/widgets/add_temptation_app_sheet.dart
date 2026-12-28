import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/blocked_app_entity.dart';
import '../../domain/entities/temptation_app_entity.dart';
import '../../data/models/temptation_app_model.dart';
import '../../data/models/temptation_app_presets.dart';

class AddTemptationAppSheet extends StatefulWidget {
  final List<BlockedAppEntity> installedApps;
  final Function(TemptationAppEntity) onAdd;

  const AddTemptationAppSheet({
    super.key,
    required this.installedApps,
    required this.onAdd,
  });

  static Future<void> show(
    BuildContext context, {
    required List<BlockedAppEntity> installedApps,
    required Function(TemptationAppEntity) onAdd,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTemptationAppSheet(
        installedApps: installedApps,
        onAdd: onAdd,
      ),
    );
  }

  @override
  State<AddTemptationAppSheet> createState() => _AddTemptationAppSheetState();
}

class _AddTemptationAppSheetState extends State<AddTemptationAppSheet> {
  String _searchQuery = '';
  BlockedAppEntity? _selectedApp;

  final TextEditingController _appNameController = TextEditingController();
  final TextEditingController _packageNameController = TextEditingController();
  final TextEditingController _domainsController = TextEditingController();
  final TextEditingController _keywordsController = TextEditingController();

  @override
  void dispose() {
    _appNameController.dispose();
    _packageNameController.dispose();
    _domainsController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  void _selectApp(BlockedAppEntity app) {
    setState(() {
      _selectedApp = app;
      _appNameController.text = app.appName;
      _packageNameController.text = app.packageName;

      // Check if we have preset domains and keywords for this app
      final preset = TemptationAppPresets.findPreset(app.packageName, app.appName);
      if (preset != null) {
        _domainsController.text = preset.associatedDomains.join(', ');
        _keywordsController.text = preset.associatedKeywords.join(', ');
      } else {
        // Auto-infer domain from app name
        final cleanName = app.appName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
        _domainsController.text = '$cleanName.com';
        _keywordsController.text = '${app.appName}, $cleanName';
      }
    });
  }

  void _selectPreset(TemptationAppModel preset) {
    setState(() {
      _selectedApp = BlockedAppEntity(
        packageName: preset.packageName,
        appName: preset.appName,
      );
      _appNameController.text = preset.appName;
      _packageNameController.text = preset.packageName;
      _domainsController.text = preset.associatedDomains.join(', ');
      _keywordsController.text = preset.associatedKeywords.join(', ');
    });
  }

  void _selectCustomQuery(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;

    final preset = TemptationAppPresets.findPreset(clean);
    if (preset != null) {
      _selectPreset(preset);
      return;
    }

    // Infer domains and app name from query
    var host = clean.toLowerCase()
        .replaceAll(RegExp(r'^https?:\/\/'), '')
        .replaceAll(RegExp(r'^www\.'), '')
        .split('/')[0]
        .split('?')[0]
        .split('#')[0]
        .trim();

    String appName = clean;
    String pkgName = 'custom.${clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';

    if (host.contains('.')) {
      final parts = host.split('.');
      appName = parts[0].isNotEmpty ? '${parts[0][0].toUpperCase()}${parts[0].substring(1)}' : host;
      pkgName = 'custom.${host.replaceAll('.', '_')}';
    } else {
      host = '$clean.com';
    }

    setState(() {
      _selectedApp = BlockedAppEntity(
        packageName: pkgName,
        appName: appName,
      );
      _appNameController.text = appName;
      _packageNameController.text = pkgName;
      _domainsController.text = host;
      _keywordsController.text = '$appName, ${host.split('.')[0]}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Drag handle
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shield_outlined, color: Color(0xFFE53935), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إضافة تطبيق إلى قائمة الحماية والتركيز',
                        style: GoogleFonts.rubik(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        'يُحظر تشغيل التطبيق + يُحظر البحث عنه أو فتحه في كروم',
                        style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 24),

          Expanded(
            child: _selectedApp == null ? _buildAppSelectionView(isDark) : _buildAppConfigurationView(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildAppSelectionView(bool isDark) {
    final filtered = widget.installedApps.where((a) {
      final q = _searchQuery.toLowerCase();
      return a.appName.toLowerCase().contains(q) || a.packageName.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Recommended Presets Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تطبيقات شائعة موصى بها:',
                style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: TemptationAppPresets.defaults.map((preset) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ActionChip(
                        avatar: const Icon(Icons.bolt_rounded, size: 16, color: AppColors.goldBonus),
                        label: Text(preset.appName, style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.w600)),
                        backgroundColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onPressed: () => _selectPreset(preset),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            textInputAction: TextInputAction.search,
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) {
                _selectCustomQuery(val.trim());
              }
            },
            decoration: InputDecoration(
              hintText: 'ابحث في تطبيقات هاتفك (مثلاً: X، تويتر، متصفح)...',
              hintStyle: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              filled: true,
              fillColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),

        if (_searchQuery.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _selectCustomQuery(_searchQuery.trim()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.add_circle_rounded, color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تخصيص وإضافة: "${_searchQuery.trim()}"',
                            style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                          ),
                          Text(
                            'حظر التطبيق أو الرابط فوراً حتى لو لم يكن مثبتاً الآن',
                            style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ],

        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'أو اختر من تطبيقات الهاتف المثبتة:',
            style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
          ),
        ),
        const SizedBox(height: 6),

        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search_off_rounded, size: 36, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(
                        'لا توجد تطبيقات مطابقة مثبتة على الهاتف',
                        style: GoogleFonts.rubik(color: AppColors.textSecondaryLight, fontSize: 13),
                      ),
                      if (_searchQuery.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'يمكنك الضغط على بطاقة الإضافة أعلاه لإدراجه كباب فتنة محظور',
                          style: GoogleFonts.rubik(color: Colors.grey, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final app = filtered[index];
                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      tileColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight.withValues(alpha: 0.6),
                      leading: app.iconBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(app.iconBytes!, width: 38, height: 38, fit: BoxFit.cover),
                            )
                          : const Icon(Icons.apps, color: AppColors.primary),
                      title: Text(app.appName, style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      subtitle: Text(app.packageName, style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () => _selectApp(app),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAppConfigurationView(bool isDark) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Selected App Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedApp!.appName,
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      _selectedApp!.packageName,
                      style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedApp = null),
                child: Text('تغيير', style: GoogleFonts.rubik(fontSize: 12, color: AppColors.primary)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Domain interception explanation
        Text(
          '1. مواقع وروابط الويب التابعة للتطبيق (لحظرها في كروم):',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          'إذا حاول فتح المتصفح والدخول إلى الموقع بدلاً من التطبيق، فسيتم حظرها فوراً (افصل بين الروابط بفاصلة):',
          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _domainsController,
          decoration: InputDecoration(
            hintText: 'مثال: twitter.com, x.com, t.co',
            hintStyle: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
            filled: true,
            fillColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),

        const SizedBox(height: 18),

        // Keywords interception explanation
        Text(
          '2. مصطلحات البحث غير المباشرة (قطع طرق اللف والدوران):',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          'إذا بحث في جوجل أو شريط العناوين عن هذه الكلمات، فستظهر شاشة الاستعاذة والتذكير فوراً:',
          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _keywordsController,
          decoration: InputDecoration(
            hintText: 'مثال: تويتر, twitter, x.com',
            hintStyle: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
            filled: true,
            fillColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),

        const SizedBox(height: 24),

        // Confirm Button
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE53935),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 3,
          ),
          onPressed: () {
            final appName = _appNameController.text.trim();
            final pkg = _packageNameController.text.trim();
            if (appName.isEmpty || pkg.isEmpty) return;

            final rawDomains = _domainsController.text
                .split(',')
                .map((e) => e.trim().toLowerCase()
                    .replaceAll(RegExp(r'^https?:\/\/'), '')
                    .replaceAll(RegExp(r'^www\.'), '')
                    .split('/')[0]
                    .split('?')[0]
                    .split('#')[0]
                    .trim())
                .where((e) => e.isNotEmpty)
                .toSet();

            final Set<String> expandedDomains = {...rawDomains};
            final Set<String> expandedKeywords = _keywordsController.text
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet();

            // Twin aliases expansion
            for (final d in rawDomains) {
              if (d == 'twitter.com' || d == 'x.com') {
                expandedDomains.addAll(['twitter.com', 'x.com', 't.co', 'mobile.twitter.com']);
                expandedKeywords.addAll(['twitter', 'تويتر', 'x.com', 'منصة إكس', 'منصة x']);
              } else if (d == 'reddit.com') {
                expandedDomains.addAll(['reddit.com', 'redd.it', 'old.reddit.com']);
                expandedKeywords.addAll(['reddit', 'ريديت']);
              } else if (d == 'tiktok.com') {
                expandedDomains.addAll(['tiktok.com', 'vt.tiktok.com']);
                expandedKeywords.addAll(['tiktok', 'تيك توك']);
              }
            }

            final entity = TemptationAppEntity(
              packageName: pkg,
              appName: appName,
              associatedDomains: expandedDomains.toList(),
              associatedKeywords: expandedKeywords.toList(),
              isBlocked: true,
            );

            widget.onAdd(entity);
            Navigator.pop(context);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_rounded, size: 20),
              const SizedBox(width: 8),
              Text(
                'تأكيد الحظر في التطبيقات والمتصفح 🛡️',
                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }
}
