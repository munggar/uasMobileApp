import 'package:material_ui/material_ui.dart';

@immutable
class TouchlineTheme extends ThemeExtension<TouchlineTheme> {
  const TouchlineTheme({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceMuted,
    required this.contentPrimary,
    required this.contentSecondary,
    required this.contentMuted,
    required this.contentOnAccent,
    required this.border,
    required this.accent,
    required this.accentSecondary,
    required this.success,
    required this.warning,
    required this.error,
    required this.live,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceMuted;
  final Color contentPrimary;
  final Color contentSecondary;
  final Color contentMuted;
  final Color contentOnAccent;
  final Color border;
  final Color accent;
  final Color accentSecondary;
  final Color success;
  final Color warning;
  final Color error;
  final Color live;

  static const light = TouchlineTheme(
    canvas: Color(0xfff4f6f9),
    surface: Color(0xffffffff),
    surfaceRaised: Color(0xffffffff),
    surfaceMuted: Color(0xffe9eef4),
    contentPrimary: Color(0xff142033),
    contentSecondary: Color(0xff526176),
    contentMuted: Color(0xff77869a),
    contentOnAccent: Color(0xff142033),
    border: Color(0xffdce3ec),
    accent: Color(0xff7fae22),
    accentSecondary: Color(0xff218a64),
    success: Color(0xff218a64),
    warning: Color(0xffa66a00),
    error: Color(0xffd83f57),
    live: Color(0xffd83f57),
  );

  static const dark = TouchlineTheme(
    canvas: Color(0xff0b1220),
    surface: Color(0xff111c2d),
    surfaceRaised: Color(0xff1d2b40),
    surfaceMuted: Color(0xff172438),
    contentPrimary: Color(0xfff4f7fb),
    contentSecondary: Color(0xffa5b3c6),
    contentMuted: Color(0xff8291a6),
    contentOnAccent: Color(0xff0b1220),
    border: Color(0xff26364d),
    accent: Color(0xffb8f34a),
    accentSecondary: Color(0xff64d8a5),
    success: Color(0xff64d8a5),
    warning: Color(0xffffc857),
    error: Color(0xffff647c),
    live: Color(0xffff647c),
  );

  static TouchlineTheme of(BuildContext context) =>
      Theme.of(context).extension<TouchlineTheme>() ?? light;

  @override
  TouchlineTheme copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceMuted,
    Color? contentPrimary,
    Color? contentSecondary,
    Color? contentMuted,
    Color? contentOnAccent,
    Color? border,
    Color? accent,
    Color? accentSecondary,
    Color? success,
    Color? warning,
    Color? error,
    Color? live,
  }) => TouchlineTheme(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    contentPrimary: contentPrimary ?? this.contentPrimary,
    contentSecondary: contentSecondary ?? this.contentSecondary,
    contentMuted: contentMuted ?? this.contentMuted,
    contentOnAccent: contentOnAccent ?? this.contentOnAccent,
    border: border ?? this.border,
    accent: accent ?? this.accent,
    accentSecondary: accentSecondary ?? this.accentSecondary,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    live: live ?? this.live,
  );

  @override
  TouchlineTheme lerp(ThemeExtension<TouchlineTheme>? other, double t) {
    if (other is! TouchlineTheme) return this;
    return TouchlineTheme(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      contentPrimary: Color.lerp(contentPrimary, other.contentPrimary, t)!,
      contentSecondary: Color.lerp(
        contentSecondary,
        other.contentSecondary,
        t,
      )!,
      contentMuted: Color.lerp(contentMuted, other.contentMuted, t)!,
      contentOnAccent: Color.lerp(contentOnAccent, other.contentOnAccent, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      live: Color.lerp(live, other.live, t)!,
    );
  }
}

abstract final class TouchlineSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x10 = 40.0;
  static const compactGutter = 16.0;
  static const wideGutter = 32.0;
  static const contentMaxWidth = 1120.0;
  static const desktopBreakpoint = 720.0;
}

abstract final class TouchlineTypography {
  static const display = 'Barlow Condensed';
  static const body = 'IBM Plex Sans';

  static const titleScale = 32.0;
  static const sectionScale = 22.0;
  static const scoreScale = 48.0;
  static const bodyScale = 14.0;
  static const labelScale = 11.0;
}
