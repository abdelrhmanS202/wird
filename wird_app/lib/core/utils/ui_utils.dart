import 'package:flutter/material.dart';
export 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Helper class providing responsive dimensions, screen metrics,
/// and adaptive spacing utilities across the application.
class UIUtils {
  UIUtils._();

  // Screen dimensions
  static double get screenWidth => 1.sw;
  static double get screenHeight => 1.sh;

  // Responsive size helpers
  static double w(double width) => width.w;
  static double h(double height) => height.h;
  static double sp(double fontSize) => fontSize.sp;
  static double r(double radius) => radius.r;

  // Responsive spacing shortcuts
  static SizedBox verticalSpace(double height) => SizedBox(height: height.h);
  static SizedBox horizontalSpace(double width) => SizedBox(width: width.w);

  // Common quick vertical gaps
  static SizedBox get vSpace4 => SizedBox(height: 4.h);
  static SizedBox get vSpace6 => SizedBox(height: 6.h);
  static SizedBox get vSpace8 => SizedBox(height: 8.h);
  static SizedBox get vSpace10 => SizedBox(height: 10.h);
  static SizedBox get vSpace12 => SizedBox(height: 12.h);
  static SizedBox get vSpace14 => SizedBox(height: 14.h);
  static SizedBox get vSpace16 => SizedBox(height: 16.h);
  static SizedBox get vSpace18 => SizedBox(height: 18.h);
  static SizedBox get vSpace20 => SizedBox(height: 20.h);
  static SizedBox get vSpace24 => SizedBox(height: 24.h);
  static SizedBox get vSpace32 => SizedBox(height: 32.h);

  // Common quick horizontal gaps
  static SizedBox get hSpace4 => SizedBox(width: 4.w);
  static SizedBox get hSpace6 => SizedBox(width: 6.w);
  static SizedBox get hSpace8 => SizedBox(width: 8.w);
  static SizedBox get hSpace10 => SizedBox(width: 10.w);
  static SizedBox get hSpace12 => SizedBox(width: 12.w);
  static SizedBox get hSpace14 => SizedBox(width: 14.w);
  static SizedBox get hSpace16 => SizedBox(width: 16.w);
  static SizedBox get hSpace20 => SizedBox(width: 20.w);
}
