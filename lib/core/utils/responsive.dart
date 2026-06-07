import 'package:flutter/widgets.dart';

class Responsive {
  const Responsive._();

  static bool isMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 600;
  }

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= 600 && width < 1024;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= 1024;
  }

  static double pagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1200) return 28;
    if (width >= 600) return 22;
    return 16;
  }

  static double panelPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1200) return 30;
    if (width >= 600) return 24;
    return 18;
  }

  static double titleSize(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1200) return 36;
    if (width >= 600) return 32;
    return 26;
  }

  static double cardRadius(BuildContext context) {
    return isMobile(context) ? 24 : 32;
  }
}
