import 'package:flutter/material.dart';

class HoverScaleWrapper extends StatefulWidget {
  final Widget child;
  final double scale;
  final double translateY;
  final Duration duration;

  const HoverScaleWrapper({
    super.key,
    required this.child,
    this.scale = 1.0,
    this.translateY = 0.0,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  State<HoverScaleWrapper> createState() => _HoverScaleWrapperState();
}

class _HoverScaleWrapperState extends State<HoverScaleWrapper> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _translateAnimation;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: widget.scale).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _translateAnimation = Tween<double>(begin: 0.0, end: widget.translateY).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _onHover(true),
      onExit: (_) => _onHover(false),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform(
            transform: Matrix4.identity()
              ..translate(0.0, _translateAnimation.value, 0.0)
              ..scale(_scaleAnimation.value),
            alignment: Alignment.center,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }

  void _onHover(bool hovering) {
    setState(() {
      _isHovering = hovering;
    });
    if (hovering) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }
}
