import 'package:flutter/material.dart';

class RewardTier {
  final String name;
  final String emoji;
  final int minPoints;
  final Color color;
  final String description;

  const RewardTier({
    required this.name,
    required this.emoji,
    required this.minPoints,
    required this.color,
    required this.description,
  });
}

class RewardPoints {
  static const int pointsPerDonation = 10;
  static const int pointsPerApproval = 5;

  static const List<RewardTier> tiers = [
    RewardTier(
      name: 'Starter',
      emoji: '🌱',
      minPoints: 0,
      color: Color(0xFF78909C),
      description: 'Begin your donation journey',
    ),
    RewardTier(
      name: 'Helper',
      emoji: '💛',
      minPoints: 10,
      color: Color(0xFFFFB300),
      description: 'Making a difference',
    ),
    RewardTier(
      name: 'Guardian',
      emoji: '🧡',
      minPoints: 30,
      color: Color(0xFFFF7043),
      description: 'Protecting lives',
    ),
    RewardTier(
      name: 'Hero',
      emoji: '❤️',
      minPoints: 80,
      color: Color(0xFFE53935),
      description: 'A true life-saver',
    ),
    RewardTier(
      name: 'Legend',
      emoji: '👑',
      minPoints: 150,
      color: Color(0xFFFFD700),
      description: 'An icon of generosity',
    ),
  ];

  static int calculatePoints(int totalDonations) {
    return totalDonations * pointsPerDonation;
  }

  static RewardTier currentTier(int points) {
    RewardTier current = tiers.first;
    for (final tier in tiers) {
      if (points >= tier.minPoints) {
        current = tier;
      }
    }
    return current;
  }

  static RewardTier? nextTier(int points) {
    for (int i = tiers.length - 1; i >= 0; i--) {
      if (points < tiers[i].minPoints) {
        // Keep looking for the next one above current
      }
    }
    final current = currentTier(points);
    final idx = tiers.indexOf(current);
    if (idx < tiers.length - 1) return tiers[idx + 1];
    return null;
  }

  static double progressToNext(int points) {
    final current = currentTier(points);
    final next = nextTier(points);
    if (next == null) return 1.0;
    final range = next.minPoints - current.minPoints;
    final earned = points - current.minPoints;
    return (earned / range).clamp(0.0, 1.0);
  }

  static int pointsToNext(int points) {
    final next = nextTier(points);
    if (next == null) return 0;
    return next.minPoints - points;
  }
}
