import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SubtleAnimatedBackground extends StatefulWidget {
  const SubtleAnimatedBackground({super.key});

  @override
  State<SubtleAnimatedBackground> createState() => _SubtleAnimatedBackgroundState();
}

class _SubtleAnimatedBackgroundState extends State<SubtleAnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: LinePainter(_controller.value),
          child: Container(),
        );
      },
    );
  }
}

class LinePainter extends CustomPainter {
  final double progress;
  LinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 5; i++) {
      final y = (size.height * (i / 4) + (progress * 100)) % size.height;
      paint.shader = LinearGradient(
        colors: [
          AppColors.blue600.withValues(alpha: 0.0),
          AppColors.green500.withValues(alpha: 0.2),
          AppColors.blue600.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, y, size.width, 2));

      final path = Path();
      path.moveTo(0, y);
      path.quadraticBezierTo(size.width / 2, y + 50, size.width, y);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(LinePainter oldDelegate) => true;
}