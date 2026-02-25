import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/eligibility_checker.dart';
import '../utils/app_theme.dart';

class CountdownWidget extends StatelessWidget {
  final DateTime? lastDonationDate;

  const CountdownWidget({super.key, this.lastDonationDate});

  @override
  Widget build(BuildContext context) {
    final isEligible = EligibilityChecker.isEligible(lastDonationDate);
    final progress = EligibilityChecker.getEligibilityProgress(
      lastDonationDate,
    );
    final daysLeft = EligibilityChecker.getDaysUntilEligible(lastDonationDate);
    final totalDays = EligibilityChecker.minimumDaysBetweenDonations;
    final daysPassed = lastDonationDate == null
        ? totalDays
        : DateTime.now()
              .difference(lastDonationDate!)
              .inDays
              .clamp(0, totalDays);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isEligible
              ? [const Color(0xFF2ECC71), const Color(0xFF27AE60)]
              : [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isEligible ? const Color(0xFF2ECC71) : AppColors.primary)
                .withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular arc countdown
          SizedBox(
            width: 100,
            height: 100,
            child: CustomPaint(
              painter: _ArcPainter(progress: progress, isEligible: isEligible),
              child: Center(
                child: isEligible
                    ? const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.favorite, color: Colors.white, size: 26),
                          SizedBox(height: 2),
                          Text(
                            'Ready!',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$daysLeft',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 26,
                            ),
                          ),
                          const Text(
                            'days',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          // Right-side info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEligible
                      ? 'You\'re Ready to Donate!'
                      : 'Next Eligible Donation',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isEligible
                      ? 'Your body has fully recovered. Go save a life today! 💪'
                      : 'Your body needs a bit more time to fully recover before your next donation.',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isEligible
                      ? 'Recovery complete ✓'
                      : '$daysPassed / $totalDays days recovered',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final bool isEligible;

  _ArcPainter({required this.progress, required this.isEligible});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 7.0;

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final fgPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) =>
      old.progress != progress || old.isEligible != isEligible;
}
