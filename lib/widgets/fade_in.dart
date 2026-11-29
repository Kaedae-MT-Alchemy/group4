import 'package:flutter/material.dart';

/// Fades and slides a widget in the first time it appears. It does nothing
/// when the device asks for reduced motion (MediaQuery.disableAnimations).
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final double distance;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.distance = 14,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    const base = 420;
    final total = base + delay.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay.inMilliseconds / total, 1,
          curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * distance),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
