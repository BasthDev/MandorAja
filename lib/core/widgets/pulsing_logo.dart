import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PulsingLogo extends StatefulWidget {
  const PulsingLogo({super.key, this.height = 220});

  final double height;

  @override
  State<PulsingLogo> createState() => _PulsingLogoState();
}

class _PulsingLogoState extends State<PulsingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final logo = Image.asset('assets/logo.jpg', height: widget.height);

    return Scaffold(
      backgroundColor: AppTheme.surfaceWhite,
      body: Center(
        child: disableAnim
            ? logo
            : ScaleTransition(scale: _scale, child: logo),
      ),
    );
  }
}
