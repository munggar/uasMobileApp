import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/config/ball.dart';

class TeamLogo extends StatelessWidget {
  const TeamLogo({
    super.key,
    required this.teamName,
    this.crestUrl,
    this.size = 38,
    this.imageProviderOverride,
  });

  final String teamName;
  final String? crestUrl;
  final double size;

  /// Allows image failure behavior to be exercised without a live network.
  final ImageProvider<Object>? imageProviderOverride;

  String get _initials {
    final words = teamName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty);
    if (words.isEmpty) return 'FC';
    final parts = words
        .take(2)
        .map((word) => word.substring(0, 1).toUpperCase());
    return parts.join();
  }

  @override
  Widget build(BuildContext context) {
    final url = crestUrl?.trim();
    final uri = url == null || url.isEmpty ? null : Uri.tryParse(url);
    final validUri =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;

    return Semantics(
      image: true,
      label: 'Lambang $teamName',
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Ball.green
                : Ball.paper,
            shape: BoxShape.circle,
            border: Border.all(color: Ball.green.withValues(alpha: .16)),
          ),
          child: !validUri && imageProviderOverride == null
              ? _fallback(context)
              : Padding(
                  padding: EdgeInsets.all(size * .1),
                  child: _image(context, validUri ? url : null),
                ),
        ),
      ),
    );
  }

  Widget _image(BuildContext context, String? url) {
    final provider = imageProviderOverride;
    if (provider != null) {
      return Image(
        image: provider,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, syncLoaded) =>
            syncLoaded || frame != null ? child : _loading(context),
        errorBuilder: (context, error, stack) => _fallback(context),
      );
    }
    final source = url!;
    if (kIsWeb) {
      return Image.network(
        source,
        fit: BoxFit.contain,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        frameBuilder: (context, child, frame, syncLoaded) =>
            syncLoaded || frame != null ? child : _loading(context),
        errorBuilder: (context, _, _) => _fallback(context),
      );
    }
    if (Uri.parse(source).path.toLowerCase().endsWith('.svg')) {
      return SvgPicture.network(
        source,
        fit: BoxFit.contain,
        placeholderBuilder: _loading,
        errorBuilder: (context, _, _) => _fallback(context),
      );
    }
    return Image.network(
      source,
      fit: BoxFit.contain,
      frameBuilder: (context, child, frame, syncLoaded) =>
          syncLoaded || frame != null ? child : _loading(context),
      errorBuilder: (context, _, _) => _fallback(context),
    );
  }

  Widget _loading(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: 14,
      child: CircularProgressIndicator(
        strokeWidth: 1.5,
        color: Theme.of(context).brightness == Brightness.dark
            ? Ball.lime
            : Ball.green,
      ),
    ),
  );

  Widget _fallback(BuildContext context) => Center(
    child: Text(
      _initials,
      key: const ValueKey('team-logo-fallback'),
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Theme.of(context).brightness == Brightness.dark
            ? Ball.lime
            : Ball.green,
        fontSize: (size * .29).clamp(9, 16),
        fontWeight: FontWeight.w900,
        letterSpacing: -.3,
      ),
    ),
  );
}
