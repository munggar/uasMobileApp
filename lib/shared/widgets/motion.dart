import 'package:material_ui/material_ui.dart';

import '../../core/config/touchline_theme.dart';

/// Short entrance continuity; system Reduce Motion keeps content at rest.
class EntranceMotion extends StatelessWidget {
  const EntranceMotion({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 280) + delay,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, reduced ? 0 : 8 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A restrained stacked-card deck used behind the featured match carousel.
class StackedCards extends StatelessWidget {
  const StackedCards({
    super.key,
    required this.child,
    this.height = 236,
  });

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    final cardHeight = height - 16;
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            height: cardHeight,
            child: _DeckLayer(
              color: tokens.surfaceRaised,
              border: tokens.border,
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            height: cardHeight,
            child: _DeckLayer(
              color: tokens.surfaceMuted,
              border: tokens.border.withValues(alpha: .7),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckLayer extends StatelessWidget {
  const _DeckLayer({required this.color, required this.border});

  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .045),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    ),
  );
}

/// Smoothly counts between values while keeping digits aligned.
class NumberTicker extends StatelessWidget {
  const NumberTicker({
    super.key,
    required this.value,
    this.placeholder = '–',
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 620),
  });

  final int? value;
  final String placeholder;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (value == null) return Text(placeholder, style: style);

    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '$prefix$value$suffix',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: value!.toDouble()),
          duration: reduced ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
          builder: (context, current, _) => Text(
            '$prefix${current.round()}$suffix',
            style: style,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

/// A one-shot, deterministic scramble reveal for short editorial headings.
class ScrambleText extends StatefulWidget {
  const ScrambleText({
    super.key,
    required this.text,
    this.style,
    this.duration = const Duration(milliseconds: 880),
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  State<ScrambleText> createState() => _ScrambleTextState();
}

class _ScrambleTextState extends State<ScrambleText>
    with SingleTickerProviderStateMixin {
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ0123456789';
  late final AnimationController _controller;
  bool _reduced = false;
  bool _motionInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!_motionInitialized || reduced != _reduced) {
      _motionInitialized = true;
      _reduced = reduced;
      if (reduced) {
        _controller.stop();
        _controller.value = 1;
      } else if (!_controller.isCompleted && !_controller.isAnimating) {
        _controller.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant ScrambleText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.text != widget.text) {
      if (_reduced) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  String _scrambledText(double progress) {
    final characters = widget.text.split('');
    final revealCount = (characters.length * progress).floor();
    final frame = (progress * 29).floor();
    final result = StringBuffer();

    for (var index = 0; index < characters.length; index++) {
      final character = characters[index];
      if (index < revealCount ||
          character.trim().isEmpty ||
          !RegExp(r'[A-Za-z0-9]').hasMatch(character)) {
        result.write(character);
      } else {
        final alphabetIndex = (index * 11 + frame * 7) % _alphabet.length;
        result.write(_alphabet[alphabetIndex]);
      }
    }
    return result.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduced) {
      return Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
      );
    }

    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Text(
            _scrambledText(_controller.value),
            style: widget.style,
            textAlign: widget.textAlign,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class PressMotion extends StatefulWidget {
  const PressMotion({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<PressMotion> createState() => _PressMotionState();
}

class _PressMotionState extends State<PressMotion> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return InkWell(
      onTap: widget.onTap,
      onHighlightChanged: _setPressed,
      child: AnimatedScale(
        scale: !reduced && _pressed ? .985 : 1,
        duration: reduced ? Duration.zero : const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
