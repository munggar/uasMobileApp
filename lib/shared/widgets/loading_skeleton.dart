import 'package:material_ui/material_ui.dart';

import '../../core/config/touchline_theme.dart';
import 'motion.dart';

enum FootballSkeletonType {
  matches,
  standings,
  list,
  detail,
  search,
  featured,
  page,
}

/// A lightweight, theme-aware shimmer used while pages or API data load.
class FootballSkeleton extends StatefulWidget {
  const FootballSkeleton({
    super.key,
    this.type = FootballSkeletonType.matches,
    this.lines = 4,
    this.padding = const EdgeInsets.all(16),
  });

  final FootballSkeletonType type;
  final int lines;
  final EdgeInsetsGeometry padding;

  @override
  State<FootballSkeleton> createState() => _FootballSkeletonState();
}

class _FootballSkeletonState extends State<FootballSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.skeletonSweep,
  );
  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion == reduced && (_controller.isAnimating || reduced)) {
      return;
    }
    _reducedMotion = reduced;
    if (reduced) {
      _controller.stop();
      _controller.value = 0;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    final base = tokens.surfaceMuted;
    final highlight = Color.lerp(base, tokens.surfaceRaised, .72)!;
    final content = Padding(
      padding: widget.padding,
      child: _layout(context, widget.type, widget.lines, base),
    );

    return Semantics(
      label: 'Memuat konten',
      liveRegion: true,
      child: ExcludeSemantics(
        child: _reducedMotion
            ? content
            : AnimatedBuilder(
                animation: _controller,
                child: content,
                builder: (context, child) => ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (bounds) {
                    final offset = -1.4 + (_controller.value * 2.8);
                    return LinearGradient(
                      begin: Alignment(offset, 0),
                      end: Alignment(offset + 1.4, 0),
                      colors: [base, highlight, base],
                      stops: const [0.1, 0.5, 0.9],
                    ).createShader(bounds);
                  },
                  child: child,
                ),
              ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    FootballSkeletonType type,
    int lines,
    Color color,
  ) {
    switch (type) {
      case FootballSkeletonType.matches:
        return Column(children: List.generate(lines, (_) => _matchCard(color)));
      case FootballSkeletonType.standings:
        return Column(
          children: [
            _standingHeader(color),
            ...List.generate(lines, (i) => _standingRow(color, i)),
          ],
        );
      case FootballSkeletonType.list:
      case FootballSkeletonType.search:
        return Column(children: List.generate(lines, (_) => _listRow(color)));
      case FootballSkeletonType.detail:
        return _detail(color);
      case FootballSkeletonType.featured:
        return _featured(color);
      case FootballSkeletonType.page:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _bar(color, width: 120, height: 11),
            const SizedBox(height: 12),
            _bar(color, width: 220, height: 24),
            const SizedBox(height: 22),
            ...List.generate(3, (_) => _listRow(color)),
          ],
        );
    }
  }

  Widget _matchCard(Color color) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _bar(color, width: 72, height: 9),
            const Spacer(),
            _bar(color, width: 42, height: 9),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            _crest(color),
            const SizedBox(width: 10),
            Expanded(child: _bar(color, height: 13)),
            const SizedBox(width: 14),
            _bar(color, width: 48, height: 19),
            const SizedBox(width: 14),
            Expanded(child: _bar(color, height: 13)),
            const SizedBox(width: 10),
            _crest(color),
          ],
        ),
      ],
    ),
  );

  Widget _standingHeader(Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        _bar(color, width: 24, height: 9),
        const SizedBox(width: 12),
        Expanded(child: _bar(color, width: 90, height: 9)),
        ...List.generate(
          4,
          (_) => Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _bar(color, width: 18, height: 9),
          ),
        ),
      ],
    ),
  );

  Widget _standingRow(Color color, int index) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        _bar(color, width: 20, height: 12),
        const SizedBox(width: 12),
        _crest(color, size: 22),
        const SizedBox(width: 9),
        Expanded(child: _bar(color, height: 12, width: 110 + (index % 3) * 18)),
        ...List.generate(
          4,
          (_) => Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _bar(color, width: 18, height: 12),
          ),
        ),
      ],
    ),
  );

  Widget _listRow(Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: [
        _crest(color, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(color, width: 150, height: 13),
              const SizedBox(height: 8),
              _bar(color, width: 100, height: 9),
            ],
          ),
        ),
        _bar(color, width: 22, height: 16),
      ],
    ),
  );

  Widget _detail(Color color) => Column(
    children: [
      _bar(color, width: 130, height: 10),
      const SizedBox(height: 20),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .45),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _teamBlock(color)),
                _bar(color, width: 32, height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _bar(color, width: 12, height: 24),
                ),
                _bar(color, width: 32, height: 28),
                Expanded(child: _teamBlock(color)),
              ],
            ),
            const SizedBox(height: 22),
            _bar(color, width: 125, height: 10),
          ],
        ),
      ),
      const SizedBox(height: 24),
      ...List.generate(4, (_) => _listRow(color)),
    ],
  );

  Widget _featured(Color color) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        _bar(color, width: 90, height: 9),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _teamBlock(color)),
            _bar(color, width: 68, height: 24),
            Expanded(child: _teamBlock(color)),
          ],
        ),
        const SizedBox(height: 14),
        _bar(color, width: 128, height: 9),
      ],
    ),
  );

  Widget _teamBlock(Color color) => Column(
    children: [
      _crest(color, size: 38),
      const SizedBox(height: 8),
      _bar(color, width: 64, height: 10),
    ],
  );

  Widget _crest(Color color, {double size = 28}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _bar(Color color, {double? width, required double height}) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );
}
