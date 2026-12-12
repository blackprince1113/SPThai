import 'package:flutter/material.dart';

class AnimatedScrollGuideBanner extends StatefulWidget {
  const AnimatedScrollGuideBanner({super.key});

  @override
  State<AnimatedScrollGuideBanner> createState() =>
      _AnimatedScrollGuideBannerState();
}

class _AnimatedScrollGuideBannerState extends State<AnimatedScrollGuideBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(
      begin: 4.0,
      end: -2.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.00),
            Colors.black.withValues(alpha: 0.40),
            Colors.black.withValues(alpha: 0.80),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Scroll up for the next lesson",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.2,
              shadows: [
                Shadow(
                  offset: Offset(0, 1),
                  blurRadius: 3.0,
                  color: Colors.black54,
                ),
              ],
            ),
          ),
          const SizedBox(height: 1),
          AnimatedBuilder(
            animation: _bounceAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _bounceAnimation.value),
                child: child,
              );
            },
            child: Icon(
              Icons.keyboard_double_arrow_up_rounded,
              color: primaryColor,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
