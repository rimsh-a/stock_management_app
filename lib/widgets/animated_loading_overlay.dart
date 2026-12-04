
import 'dart:math' as math;

import 'package:flutter/material.dart';

class AnimatedLoadingOverlay extends StatefulWidget {
  const AnimatedLoadingOverlay({super.key});

  @override
  State<AnimatedLoadingOverlay> createState() =>
      _AnimatedLoadingOverlayState();
}

class _AnimatedLoadingOverlayState extends State<AnimatedLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.90),
      child: SizedBox.expand(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableSize = math.min(
              constraints.maxWidth,
              constraints.maxHeight,
            );

            final loaderSize = math.min(
              100.0,
              availableSize * 0.65,
            );

            return Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: _controller.value * 2 * math.pi,
                          child: Container(
                            width: loaderSize,
                            height: loaderSize,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                colors: [
                                  Colors.green,
                                  Colors.yellow,
                                  Colors.red,
                                  Colors.green,
                                ],
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: loaderSize * 0.75,
                                height: loaderSize * 0.75,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Please Wait...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF263238),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
