import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';

class QiblaCompassScreen extends StatefulWidget {
  const QiblaCompassScreen({super.key});

  @override
  State<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends State<QiblaCompassScreen>
    with SingleTickerProviderStateMixin {
  static const EventChannel _compassChannel = EventChannel('com.wird.app/compass');

  // Kaaba Holy Sanctuary coordinates (Mecca)
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  StreamSubscription? _compassSubscription;
  double _deviceHeading = 0.0;
  double _qiblaBearing = 136.0;
  double _distanceToKaabaKm = 1250.0;
  bool _hasSensor = true;
  bool _isAligned = false;
  bool _lastAlignedHapticState = false;

  late AnimationController _swingController;
  late Animation<double> _swingAnimation;

  @override
  void initState() {
    super.initState();

    _swingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _swingAnimation = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _swingController, curve: Curves.easeInOutSine),
    );

    _initCoordinatesAndCompass();
  }

  void _syncSwingAnimation() {
    if (!_hasSensor) {
      if (!_swingController.isAnimating) {
        _swingController.repeat(reverse: true);
      }
    } else if (_swingController.isAnimating) {
      _swingController.stop();
    }
  }

  Future<void> _initCoordinatesAndCompass() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final userLat = prefs.getDouble('PREF_PRAYER_LAT') ?? prefs.getDouble('PREF_LAT') ?? 30.0444;
    final userLng = prefs.getDouble('PREF_PRAYER_LNG') ?? prefs.getDouble('PREF_LNG') ?? 31.2357;

    final bearing = _calculateBearing(userLat, userLng, _kaabaLat, _kaabaLng);
    final distance = _calculateDistance(userLat, userLng, _kaabaLat, _kaabaLng);

    setState(() {
      _qiblaBearing = bearing;
      _distanceToKaabaKm = distance;
    });

    _listenToCompassSensor();
  }

  void _listenToCompassSensor() {
    if (!mounted) return;
    try {
      _compassSubscription = _compassChannel
          .receiveBroadcastStream()
          .map((event) => (event as num).toDouble())
          .listen(
        (heading) {
          if (!mounted) return;
          // Throttle tiny sub-degree sensor jitter (< 0.5 deg) to avoid 60Hz whole-screen rebuilds
          final headingDelta = ((heading - _deviceHeading + 540) % 360 - 180).abs();
          if (_hasSensor && headingDelta < 0.5) return;

          setState(() {
            _deviceHeading = heading;
            _hasSensor = true;

            // Qibla needle offset relative to device orientation
            final diff = (_qiblaBearing - _deviceHeading + 360) % 360;
            _isAligned = diff <= 4 || diff >= 356;

            if (_isAligned && !_lastAlignedHapticState) {
              HapticFeedback.heavyImpact();
            }
            _lastAlignedHapticState = _isAligned;
          });
          _syncSwingAnimation();
        },
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _hasSensor = false;
          });
          _syncSwingAnimation();
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _hasSensor = false);
        _syncSwingAnimation();
      }
    }
  }

  double _calculateBearing(double startLat, double startLng, double endLat, double endLng) {
    final phi1 = startLat * (math.pi / 180.0);
    final phi2 = endLat * (math.pi / 180.0);
    final deltaLambda = (endLng - startLng) * (math.pi / 180.0);

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final theta = math.atan2(y, x);
    return (theta * (180.0 / math.pi) + 360.0) % 360.0;
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0; // Earth radius in km
    final dLat = (lat2 - lat1) * (math.pi / 180.0);
    final dLon = (lon2 - lon1) * (math.pi / 180.0);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * (math.pi / 180.0)) *
            math.cos(lat2 * (math.pi / 180.0)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  String _getDirectionCardinal(double deg) {
    if (deg >= 337.5 || deg < 22.5) return 'شمال';
    if (deg >= 22.5 && deg < 67.5) return 'شمال شرق';
    if (deg >= 67.5 && deg < 112.5) return 'شرق';
    if (deg >= 112.5 && deg < 157.5) return 'جنوب شرق';
    if (deg >= 157.5 && deg < 202.5) return 'جنوب';
    if (deg >= 202.5 && deg < 247.5) return 'جنوب غرب';
    if (deg >= 247.5 && deg < 292.5) return 'غرب';
    return 'شمال غرب';
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    _swingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppColors.primary;

    // Angle to rotate needle relative to the top of the phone
    final needleAngleDegrees = (_qiblaBearing - _deviceHeading + 360) % 360;

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? AppColors.textPrimaryDark : primaryColor,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'بوصلة القبلة الشريفة',
          style: GoogleFonts.rubik(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: isDark ? AppColors.textPrimaryDark : primaryColor,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              // 1. Status Indicator Banner
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: _isAligned
                      ? const Color(0xFF083B29)
                      : (isDark ? AppColors.cardDark : AppColors.surfaceVariant),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _isAligned
                          ? const Color(0xFF083B29).withValues(alpha: 0.3)
                          : Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _isAligned
                            ? const Color(0xFFE5A93C)
                            : (isDark ? const Color(0xFF1B2E26) : const Color(0xFFE8F2EC)),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isAligned ? Icons.check_circle_rounded : Icons.explore_rounded,
                        color: _isAligned
                            ? Colors.white
                            : (isDark ? const Color(0xFF76BA99) : primaryColor),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAligned
                                ? 'أنت في اتجاه القبلة تماماً'
                                : 'وجّه هاتفك نحو السهم الذهبي',
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _isAligned
                                  ? const Color(0xFFFDF7EC)
                                  : (isDark ? AppColors.textPrimaryDark : primaryColor),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isAligned
                                ? 'استقبل الكعبة المشرفة وصلِّ مطمئناً'
                                : 'زاوية القبلة: ${_qiblaBearing.toStringAsFixed(0)}° ${_getDirectionCardinal(_qiblaBearing)}',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: _isAligned
                                  ? const Color(0xFFE5A93C)
                                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),

              // 2. The Interactive Live Compass Dial
              AnimatedBuilder(
                animation: _swingAnimation,
                builder: (context, child) {
                  // If stationary or simulating, apply subtle tactile needle swing
                  final double swingOffset = _hasSensor ? 0.0 : _swingAnimation.value;
                  final double finalDegrees = needleAngleDegrees + swingOffset;
                  final double angleRadians = finalDegrees * (math.pi / 180.0);

                  return Center(
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer Compass Ring & Dial Ticks
                          Transform.rotate(
                            angle: -_deviceHeading * (math.pi / 180.0),
                            child: _buildCompassDial(isDark),
                          ),

                          // Dynamic Kaaba Needle (سهم القبلة الرايح جاي)
                          Transform.rotate(
                            angle: angleRadians,
                            child: _buildQiblaNeedle(_isAligned),
                          ),

                          // Central Kaaba Emblem
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: _isAligned
                                  ? const Color(0xFF083B29)
                                  : (isDark ? const Color(0xFF1E2F27) : const Color(0xFFF7F4EB)),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _isAligned
                                      ? const Color(0xFFE5A93C).withValues(alpha: 0.4)
                                      : Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.mosque_rounded,
                                color: _isAligned
                                    ? const Color(0xFFE5A93C)
                                    : (isDark ? AppColors.goldBonus : primaryColor),
                                size: 30,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 36),

              // 3. Information Metrics (Angle, Heading, Kaaba Distance)
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'اتجاه الهاتف',
                      value: '${_deviceHeading.toStringAsFixed(0)}°',
                      subtitle: _getDirectionCardinal(_deviceHeading),
                      isDark: isDark,
                      icon: Icons.navigation_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'زاوية القبلة',
                      value: '${_qiblaBearing.toStringAsFixed(0)}°',
                      subtitle: _getDirectionCardinal(_qiblaBearing),
                      isDark: isDark,
                      icon: Icons.explore_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'المسافة لمكة',
                      value: _distanceToKaabaKm.toStringAsFixed(0),
                      subtitle: 'كيلومتر',
                      isDark: isDark,
                      icon: Icons.place_rounded,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 4. Calibration Instructions Tip
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B2620) : const Color(0xFFF1EFE6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.tips_and_updates_rounded,
                      color: isDark ? const Color(0xFFE5A93C) : const Color(0xFFB57D1D),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'للحصول على أعلى دقة، حرّك هاتفك على شكل رقم 8 في الهواء وابتعد عن المجالات المغناطيسية.',
                        style: GoogleFonts.rubik(
                          fontSize: 11,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompassDial(bool isDark) {
    return Container(
      width: 290,
      height: 290,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16241E) : const Color(0xFFF7F5EC),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Cardinal Labels (شمال N, شرق E, جنوب S, غرب W)
          Positioned(
            top: 14,
            child: Text(
              'ش',
              style: GoogleFonts.rubik(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFD32F2F),
              ),
            ),
          ),
          Positioned(
            right: 14,
            child: Text(
              'ق',
              style: GoogleFonts.rubik(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
          ),
          Positioned(
            bottom: 14,
            child: Text(
              'ج',
              style: GoogleFonts.rubik(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
          ),
          Positioned(
            left: 14,
            child: Text(
              'غ',
              style: GoogleFonts.rubik(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
          ),

          // Compass Dial Rings & Ticks
          CustomPaint(
            size: const Size(260, 260),
            painter: _CompassTicksPainter(isDark: isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildQiblaNeedle(bool aligned) {
    return SizedBox(
      width: 44,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Upward Arrow (Pointing to Kaaba)
          Positioned(
            top: 0,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: aligned ? const Color(0xFF083B29) : const Color(0xFFE5A93C),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (aligned ? const Color(0xFF083B29) : const Color(0xFFE5A93C))
                            .withValues(alpha: 0.5),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                Container(
                  width: 6,
                  height: 70,
                  decoration: BoxDecoration(
                    color: aligned ? const Color(0xFF083B29) : const Color(0xFFE5A93C),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
          // Downward Tail
          Positioned(
            bottom: 10,
            child: Container(
              width: 4,
              height: 50,
              decoration: BoxDecoration(
                color: aligned
                    ? const Color(0xFF083B29).withValues(alpha: 0.4)
                    : const Color(0xFF7A8B84).withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required bool isDark,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: isDark ? AppColors.goldBonus : AppColors.primary),
          const SizedBox(height: 6),
          Text(
            title,
            style: GoogleFonts.rubik(
              fontSize: 10,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.rubik(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
            ),
          ),
          Text(
            subtitle,
            style: GoogleFonts.rubik(
              fontSize: 9,
              color: isDark ? AppColors.goldBonus : const Color(0xFFB57D1D),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassTicksPainter extends CustomPainter {
  final bool isDark;

  const _CompassTicksPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paintTick = Paint()
      ..color = isDark ? const Color(0xFF2C3E36) : const Color(0xFFD6DCD7)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final paintMajorTick = Paint()
      ..color = isDark ? const Color(0xFF4C6A5D) : const Color(0xFF8B9E94)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    for (int deg = 0; deg < 360; deg += 10) {
      final rad = deg * (math.pi / 180.0);
      final isMajor = deg % 30 == 0;
      final tickLength = isMajor ? 12.0 : 6.0;

      final startX = center.dx + (radius - tickLength) * math.cos(rad);
      final startY = center.dy + (radius - tickLength) * math.sin(rad);
      final endX = center.dx + radius * math.cos(rad);
      final endY = center.dy + radius * math.sin(rad);

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        isMajor ? paintMajorTick : paintTick,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CompassTicksPainter oldDelegate) => false;
}
