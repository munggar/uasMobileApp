import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const routeEnter = Duration(milliseconds: 260);
  static const routeExit = Duration(milliseconds: 180);
  static const themeChange = Duration(milliseconds: 240);
  static const tabSwitch = Duration(milliseconds: 210);
  static const filterChange = Duration(milliseconds: 180);
  static const entrance = Duration(milliseconds: 210);
  static const press = Duration(milliseconds: 110);
  static const score = Duration(milliseconds: 180);
  static const favorite = Duration(milliseconds: 180);
  static const skeletonSweep = Duration(milliseconds: 1250);

  static const enterCurve = Curves.easeOutCubic;
  static const exitCurve = Curves.easeInCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration duration(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;

  static Widget fadeSlide(
    BuildContext context,
    Animation<double> animation,
    Widget child, {
    Offset offset = const Offset(.025, 0),
  }) {
    if (reduced(context)) return child;
    final curved = animation.drive(CurveTween(curve: enterCurve));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: offset,
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: .985, end: 1).animate(curved),
          child: child,
        ),
      ),
    );
  }
}

class TouchlinePageRoute<T> extends PageRouteBuilder<T> {
  TouchlinePageRoute({
    required WidgetBuilder builder,
    bool reduceMotion = false,
  })
    : super(
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionDuration: reduceMotion
            ? Duration.zero
            : AppMotion.routeEnter,
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : AppMotion.routeExit,
        transitionsBuilder: (context, animation, _, child) => reduceMotion
            ? child
            : AppMotion.fadeSlide(context, animation, child),
      );
}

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
    final reduced = AppMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: AppMotion.duration(context, AppMotion.entrance + delay),
      curve: AppMotion.enterCurve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, reduced ? 0 : 6 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class PressMotion extends StatefulWidget {
  const PressMotion({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
  });
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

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
    final reduced = AppMotion.reduced(context);
    return InkWell(
      onTap: widget.onTap,
      borderRadius: widget.borderRadius,
      onHighlightChanged: _setPressed,
      child: AnimatedScale(
        scale: !reduced && _pressed ? .985 : 1,
        duration: AppMotion.duration(context, AppMotion.press),
        curve: AppMotion.enterCurve,
        child: widget.child,
      ),
    );
  }
}
