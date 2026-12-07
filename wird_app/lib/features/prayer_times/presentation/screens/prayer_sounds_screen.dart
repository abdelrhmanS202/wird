import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/prayer_settings_sheet.dart';

class PrayerSoundsScreen extends StatelessWidget {
  const PrayerSoundsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'أصوات الأذان والتنبيهات',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: const SafeArea(
        child: PrayerSettingsSheet(soundsOnly: true),
      ),
    );
  }
}
