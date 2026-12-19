import 'package:material_ui/material_ui.dart';

import '../../models/visit.dart';

typedef Tint = ({Color fill, Color ink});

abstract final class AppColors {
  static const background = surface;
  static const neutral = Color(0xfff4f4f5);
  static const surface = Color(0xffffffff);
  static const border = Color(0xffeaeaec);
  static const text = Color(0xff17181c);
  static const secondary = Color(0xff5b5f6a);
  static const teal = Color(0xff0e6e63);
  static const syncing = Color(0xff2457c5);
  static const failed = Color(0xffb42318);
  static const waiting = (fill: Color(0xfffff4d6), ink: Color(0xff8a5300));
  static const visits = (fill: Color(0xffdcefea), ink: Color(0xff0b4f47));
  static const synced = (fill: Color(0xffe3ecfb), ink: Color(0xff1d4590));
  static const toSync = (fill: Color(0xfffff0cc), ink: Color(0xff7a4a00));
  static Tint outcome(VisitOutcome value) => switch (value) {
    VisitOutcome.order => (fill: Color(0xffddf3e4), ink: Color(0xff17603a)),
    VisitOutcome.followUp => (fill: Color(0xfffff0cc), ink: Color(0xff8a5300)),
    VisitOutcome.declined => (fill: Color(0xffffe1e1), ink: Color(0xff9f2d2d)),
    VisitOutcome.closed => (fill: Color(0xffe6e8f5), ink: Color(0xff3f4a8a)),
  };
}
