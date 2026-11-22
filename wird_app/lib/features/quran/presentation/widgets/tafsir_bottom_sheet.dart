import 'package:flutter/material.dart';
import '../../data/models/quran_models.dart';
import 'ayah_detail_sheet.dart';

class TafsirBottomSheet {
  static void show(BuildContext context, AyahItem ayah, {bool isTajweedEnabled = true}) {
    AyahDetailSheet.show(context, ayah, isTajweedEnabled: isTajweedEnabled);
  }
}
