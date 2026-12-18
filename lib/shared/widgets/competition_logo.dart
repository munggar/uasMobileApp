import 'package:material_ui/material_ui.dart';

import '../../core/config/competitions.dart';

/// Shows the official competition emblem independently of team crests.
class CompetitionLogo extends StatelessWidget {
  const CompetitionLogo({
    super.key,
    required this.competition,
    this.size = 28,
    this.emblemUrl,
  });

  final Competition competition;
  final double size;
  final String? emblemUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = _fallback(context);
    final url = emblemUrl ?? competition.emblemUrl;
    if (url.isEmpty) return fallback;
    return SizedBox.square(
      dimension: size,
      child: Image.network(
        url,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, synchronous) =>
            synchronous || frame != null ? child : fallback,
        errorBuilder: (context, error, stackTrace) => fallback,
        semanticLabel: '${competition.displayName} emblem',
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Lambang ${competition.displayName} tidak tersedia',
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              Icons.emoji_events_outlined,
              size: size * .62,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
