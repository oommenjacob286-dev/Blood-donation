import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

// ─── Rank definition ────────────────────────────────────────────────────────

enum DonorRank {
  firstTime(
    'First-Time Donor',
    'Began the journey of giving',
    Color(0xFF546E7A),
    Icons.volunteer_activism,
    0,
  ),
  bronze(
    'Bronze Donor',
    'Building a life-saving habit',
    Color(0xFF8D6E63),
    Icons.bloodtype,
    1,
  ),
  silver(
    'Silver Donor',
    'A trusted contributor to the community',
    Color(0xFF78909C),
    Icons.bloodtype,
    4,
  ),
  gold(
    'Gold Donor',
    'An exceptional pillar of support',
    Color(0xFFB8860B),
    Icons.bloodtype,
    10,
  );

  final String label;
  final String description;
  final Color color;
  final IconData icon;
  final int minDonations;

  const DonorRank(
    this.label,
    this.description,
    this.color,
    this.icon,
    this.minDonations,
  );

  static DonorRank fromDonations(int count) {
    if (count >= 10) return gold;
    if (count >= 4) return silver;
    if (count >= 1) return bronze;
    return firstTime;
  }

  DonorRank? get nextRank {
    switch (this) {
      case firstTime:
        return bronze;
      case bronze:
        return silver;
      case silver:
        return gold;
      case gold:
        return null;
    }
  }
}

// ─── Compact badge (for profile header) ─────────────────────────────────────

class DonorRankBadge extends StatelessWidget {
  final int totalDonations;
  final bool compact;

  const DonorRankBadge({
    super.key,
    required this.totalDonations,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final rank = DonorRank.fromDonations(totalDonations);

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: rank.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: rank.color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(rank.icon, size: 13, color: rank.color),
            const SizedBox(width: 5),
            Text(
              rank.label,
              style: TextStyle(
                color: rank.color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      );
    }

    // ── Full card ──
    return _DonorRankFullCard(rank: rank, totalDonations: totalDonations);
  }
}

// ─── Full professional card ──────────────────────────────────────────────────

class _DonorRankFullCard extends StatelessWidget {
  final DonorRank rank;
  final int totalDonations;

  const _DonorRankFullCard({required this.rank, required this.totalDonations});

  @override
  Widget build(BuildContext context) {
    final next = rank.nextRank;
    final double progress = next == null
        ? 1.0
        : ((totalDonations - rank.minDonations) /
                  (next.minDonations - rank.minDonations))
              .clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: rank.color.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Rank header ──
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: rank.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(rank.icon, color: rank.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rank.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: rank.color,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rank.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              // Donation count pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: rank.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: rank.color.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    Text(
                      '$totalDonations',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: rank.color,
                      ),
                    ),
                    Text(
                      totalDonations == 1 ? 'donation' : 'donations',
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (next != null) ...[
            const SizedBox(height: 18),
            // ── Progress divider ──
            const Divider(height: 1, thickness: 0.8),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progress to ${next.label}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  '${next.minDonations - totalDonations} more',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: rank.color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade100,
                valueColor: AlwaysStoppedAnimation<Color>(rank.color),
                minHeight: 7,
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 0.8),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.verified, color: rank.color, size: 16),
                const SizedBox(width: 8),
                const Text(
                  'Highest donor tier achieved',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
