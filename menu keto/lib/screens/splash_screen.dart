import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme.dart';
import 'home_shell.dart';
import '../utils/responsive.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    // 5s polished animation (was 3s)
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000), // show for 5s
    );

    // smoother Y rotation for a 3D feel
    _rotation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: -0.12,
          end: 0.12,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 0.12,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

    // subtle pulsing scale
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.96,
          end: 1.08,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.08,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

    _ctrl.forward();

    // When animation completes (5s), navigate to HomeShell
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        // small delay to let final frame be seen
        Timer(const Duration(milliseconds: 200), () {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => const HomeShell(),
              transitionDuration: const Duration(milliseconds: 600),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    // Responsive logo: scale to a fraction of the screen and clamp
    final maxByWidth = screen.width * 0.36;
    final maxByHeight = screen.height * 0.28;
    final rawSize = math.min(math.min(maxByWidth, maxByHeight), 220.0);
    final logoSize = rawSize.clamp(96.0, 220.0);
    // previous small badge size; not used when showing a single large badge
    // kept here in case we want to revert to dual-logo layout
    return Scaffold(
      backgroundColor: KetoTheme.bgMain,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _ctrl,
                builder: (context, child) {
                  // Build 3D-ish transform
                  final rot = _rotation.value;
                  final scale = _scale.value;
                  final matrix = Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(rot)
                    ..rotateX(rot * 0.06)
                    ..multiply(Matrix4.diagonal3Values(scale, scale, scale));

                  // Show only a single, larger circular logo (badge) centered
                  final displayBadgeSize = math.min(logoSize * 1.2, 320.0);
                  return Transform(
                    transform: matrix,
                    alignment: FractionalOffset.center,
                    child: SizedBox(
                      width: displayBadgeSize,
                      height: displayBadgeSize,
                      child: Center(
                        child: Transform.scale(
                          scale: 1.0 + 0.08 * _ctrl.value,
                          child: Container(
                            width: displayBadgeSize,
                            height: displayBadgeSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: KetoTheme.accent,
                                width: math.max(2.0, displayBadgeSize * 0.03),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: math.max(
                                    10,
                                    displayBadgeSize * 0.12,
                                  ),
                                  offset: const Offset(0, 8),
                                ),
                              ],
                              image: const DecorationImage(
                                image: AssetImage('assets/mazinlogo.jpeg'),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: context.rSize(28)),
              // Loading indicator (subtle) with animated countdown
              SizedBox(
                width: context.rSize(64),
                height: context.rSize(64),
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    final secondsLeft = (5 - (_ctrl.value * 5)).ceil().clamp(
                      0,
                      5,
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: null,
                          strokeWidth: 3.8,
                          color: KetoTheme.accent,
                          backgroundColor: KetoTheme.accent.withValues(alpha: 0.12),
                        ),
                        Text(
                          secondsLeft > 0 ? '$secondsLeft' : '',
                          style: TextStyle(
                            color: KetoTheme.accent,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
