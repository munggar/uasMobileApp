import 'package:flutter/material.dart';

@immutable
class TouchlineTheme extends ThemeExtension<TouchlineTheme> {
  const TouchlineTheme({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceMuted,
    required this.contentPrimary,
    required this.contentSecondary,
    required this.contentOnPitch,
    required this.border,
    required this.pitch,
    required this.lime,
    required this.coral,
    required this.live,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceMuted;
  final Color contentPrimary;
  final Color contentSecondary;
  final Color contentOnPitch;
  final Color border;
  final Color pitch;
  final Color lime;
  final Color coral;
  final Color live;

  static const light = TouchlineTheme(
    canvas: Color(0xfff2f0e8),
    surface: Color(0xfffffdf7),
    surfaceRaised: Color(0xffffffff),
    surfaceMuted: Color(0xffe9e7de),
    contentPrimary: Color(0xff1c2621),
    contentSecondary: Color(0xff66716a),
    contentOnPitch: Color(0xfff2f0e8),
    border: Color(0xffd8d9d0),
    pitch: Color(0xff153d32),
    lime: Color(0xffc7e36a),
    coral: Color(0xffd96b46),
    live: Color(0xffbd492f),
  );

  static const dark = TouchlineTheme(
    canvas: Color(0xff101a16),
    surface: Color(0xff17231e),
    surfaceRaised: Color(0xff1d2b24),
    surfaceMuted: Color(0xff22342b),
    contentPrimary: Color(0xfff2f0e8),
    contentSecondary: Color(0xffb4beb6),
    contentOnPitch: Color(0xfff2f0e8),
    border: Color(0xff33483c),
    pitch: Color(0xff153d32),
    lime: Color(0xffc7e36a),
    coral: Color(0xffe9815c),
    live: Color(0xffff9a78),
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
    Color? contentOnPitch,
    Color? border,
    Color? pitch,
    Color? lime,
    Color? coral,
    Color? live,
  }) => TouchlineTheme(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    contentPrimary: contentPrimary ?? this.contentPrimary,
    contentSecondary: contentSecondary ?? this.contentSecondary,
    contentOnPitch: contentOnPitch ?? this.contentOnPitch,
    border: border ?? this.border,
    pitch: pitch ?? this.pitch,
    lime: lime ?? this.lime,
    coral: coral ?? this.coral,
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
      contentOnPitch: Color.lerp(contentOnPitch, other.contentOnPitch, t)!,
      border: Color.lerp(border, other.border, t)!,
      pitch: Color.lerp(pitch, other.pitch, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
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
