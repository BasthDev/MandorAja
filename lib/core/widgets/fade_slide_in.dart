import 'package:flutter/material.dart';

/// Lightweight GPU-composited micro-animation (Transform + Opacity only).
/// Respects system "Reduce Motion" settings for older/low-end devices.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 350),
    this.beginOffset = const Offset(0, -20),
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Duration duration;
  final Offset beginOffset;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(
              beginOffset.dx * (1 - value),
              beginOffset.dy * (1 - value),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
