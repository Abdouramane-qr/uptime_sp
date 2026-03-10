import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/app_auth_guard_service.dart';
import '../../../core/services/supabase_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();

    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _checkSession();
  }

  Future<void> _checkSession() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    final session = SupabaseService.client.auth.currentSession;
    if (session != null) {
      final access = await AppAuthGuardService().validateProviderAppAccess();
      if (!mounted) return;
      if (access.allowed) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
        return;
      }
      await SupabaseService.client.auth.signOut();
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.login,
        arguments: access.message ?? 'Compte non autorise dans cette application.',
      );
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Papillons/particules
          Positioned.fill(
            child: _Butterflies(controller: _c),
          ),

          // Logo (sans cadre)
          Center(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(
                  CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
                ),
                child: Image.asset(
                  'assets/logo.png',
                  width: 170,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Butterflies extends StatelessWidget {
  final AnimationController controller;
  const _Butterflies({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return CustomPaint(
          painter: _ButterflyPainter(t: controller.value),
        );
      },
    );
  }
}

class _ButterflyPainter extends CustomPainter {
  final double t; // 0..1
  _ButterflyPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    // Zone autour du logo
    final cx = size.width / 2;
    final cy = size.height / 2;

    // On dessine des "papillons" comme 2 petites ailes (formes) + un point
    // Pas d'images, tout en vectoriel => léger et stylé.
    const count = 14;

    for (int i = 0; i < count; i++) {
      // Random stable avec seed + index
      final r = _hash(i) * 1.0;

      // Orbites différentes
      final baseRadius = lerpDouble(80, 210, _fract(r * 1.37))!;
      final speed = lerpDouble(0.7, 1.8, _fract(r * 2.11))!;
      final angle = (t * 2 * pi * speed) + (r * 2 * pi);

      // Petite oscillation verticale "vol"
      final bob = sin((t * 2 * pi * (speed + 0.6)) + r * 10) * 10;

      final x = cx + cos(angle) * baseRadius;
      final y = cy + sin(angle) * (baseRadius * 0.55) + bob;

      // Taille + alpha
      final s = lerpDouble(3.5, 7.5, _fract(r * 3.7))!;
      final a = (0.25 + 0.55 * (0.5 + 0.5 * sin(angle + r * 6))).clamp(0.15, 0.75);

      // Couleurs douces (pastel) pour fond blanc
      final palette = [
        const Color(0xFF00FF40), // vert uptime
        const Color(0xFF111111), // noir doux
        const Color(0xFF6B7280), // gris
        const Color(0xFFB7F7C6), // vert pastel
      ];
      final col = palette[i % palette.length].withValues(alpha: a);

      // Dessin papillon (2 ailes)
      final wingPaint = Paint()..color = col;

      // Orientation selon la trajectoire
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + pi / 2);

      // Battement des ailes
      final flap = sin((t * 2 * pi * 3.2) + r * 12) * 0.55;
      final wingW = s * 2.2;
      final wingH = s * (1.2 + flap.abs());

      // Aile gauche
      final left = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-wingW, -wingH, -wingW * 0.55, 0)
        ..quadraticBezierTo(-wingW, wingH, 0, 0);
      canvas.drawPath(left, wingPaint);

      // Aile droite
      final right = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(wingW, -wingH, wingW * 0.55, 0)
        ..quadraticBezierTo(wingW, wingH, 0, 0);
      canvas.drawPath(right, wingPaint);

      // Corps
      final bodyPaint = Paint()
        ..color = const Color(0xFF111111).withValues(alpha: a * 0.65);
      canvas.drawCircle(const Offset(0, 0), s * 0.28, bodyPaint);

      canvas.restore();
    }
  }

  double _hash(int i) {
    // hash stable 0..1
    final x = sin(i * 999.123) * 10000;
    return x - x.floorToDouble();
  }

  double _fract(double x) => x - x.floorToDouble();

  @override
  bool shouldRepaint(covariant _ButterflyPainter oldDelegate) => oldDelegate.t != t;
}

// Helper (compat) pour lerpDouble sans dart:ui import explicite
double? lerpDouble(num? a, num? b, double t) {
  if (a == null && b == null) return null;
  a ??= 0.0;
  b ??= 0.0;
  return a + (b - a) * t;
}
