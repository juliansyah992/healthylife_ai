import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/app_transitions.dart';

class MotionReveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;
  final double initialScale;

  const MotionReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 520,
    this.offsetY = 20,
    this.initialScale = 0.975,
  });

  @override
  State<MotionReveal> createState() => _MotionRevealState();
}

class _MotionRevealState extends State<MotionReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.durationMs),
  );
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    if (widget.delayMs <= 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutQuart,
    );
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) {
        final t = curved.value;
        final dy = widget.offsetY * (1 - t);
        final scale = widget.initialScale + (1 - widget.initialScale) * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class HoverScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double hoverScale;
  final double pressScale;

  const HoverScale({
    super.key,
    required this.child,
    this.onTap,
    this.hoverScale = 1.016,
    this.pressScale = 0.975,
  });

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed
        ? widget.pressScale
        : (_hovered ? widget.hoverScale : 1.0);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: AppMotion.duration(context, 130),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class Responsive {
  Responsive._();

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 960;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= 660 && w < 960;
  }

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 660;

  static double maxContentWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1200) return 1140;
    if (w >= 960) return 960;
    return 760;
  }

  static EdgeInsets pagePadding(BuildContext context) {
    final desktop = isDesktop(context);
    final tablet = isTablet(context);
    return EdgeInsets.fromLTRB(
      desktop ? 32 : (tablet ? 24 : 20),
      desktop ? 24 : 14,
      desktop ? 32 : (tablet ? 24 : 20),
      desktop ? 40 : 112,
    );
  }
}
