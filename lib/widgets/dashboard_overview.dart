import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/app_theme.dart';

class DashboardOverview extends StatelessWidget {
  final Map<String, dynamic>? stats;
  final bool isLoading;

  const DashboardOverview({super.key, this.stats, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildStatCards(isWide),
          const SizedBox(height: AppConstants.spacingLarge),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: _buildRecentActivity()),
                const SizedBox(width: AppConstants.spacingLarge),
                Expanded(flex: 1, child: _buildBloodDistribution()),
              ],
            )
          else ...[
            _buildBloodDistribution(),
            const SizedBox(height: AppConstants.spacingLarge),
            _buildRecentActivity(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'System Overview',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(
          'Monitor blood donation activities and system health',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildStatCards(bool isWide) {
    final cards = [
      _StatCard(
        title: 'Total Users',
        value: '${stats?['totalUsers'] ?? 0}',
        icon: Icons.people,
        color: Colors.blue,
        isLoading: isLoading,
      ),
      _StatCard(
        title: 'Active Donors',
        value: '${stats?['activeDonors'] ?? 0}',
        icon: Icons.volunteer_activism,
        color: Colors.green,
        isLoading: isLoading,
      ),
      _StatCard(
        title: 'Open Requests',
        value: '${stats?['openRequests'] ?? 0}',
        icon: Icons.favorite,
        color: Colors.red,
        isLoading: isLoading,
      ),
      _StatCard(
        title: 'Completed',
        value: '${stats?['completedDonations'] ?? 0}',
        icon: Icons.check_circle,
        color: Colors.orange,
        isLoading: isLoading,
      ),
      _StatCard(
        title: '🚨 Emergency',
        value: '${stats?['emergencyRequests'] ?? 0}',
        icon: Icons.crisis_alert,
        color: Colors.deepOrange,
        isLoading: isLoading,
      ),
      _StatCard(
        title: 'Pending Reviews',
        value: '${stats?['pendingOffers'] ?? 0}',
        icon: Icons.hourglass_top,
        color: Colors.purple,
        isLoading: isLoading,
      ),
    ];

    if (isWide) {
      return Wrap(
        spacing: AppConstants.spacingMedium,
        runSpacing: AppConstants.spacingMedium,
        children: cards.map((c) => SizedBox(width: 200, child: c)).toList(),
      );
    }
    return Wrap(
      spacing: AppConstants.spacingMedium,
      runSpacing: AppConstants.spacingMedium,
      children: cards,
    );
  }

  Widget _buildBloodDistribution() {
    final Map<String, int> dist =
        (stats?['bloodGroupDistribution'] as Map<String, int>?) ?? {};

    if (dist.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            children: [
              const Text(
                'Blood Group Distribution',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              isLoading
                  ? const CircularProgressIndicator()
                  : const Text(
                      'No data yet',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      );
    }

    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.amber,
      Colors.cyan,
    ];

    final entries = dist.entries.where((e) => e.key != 'Unknown').toList();
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Blood Group Distribution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 220,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 35,
                  sections: List.generate(entries.length, (i) {
                    final entry = entries[i];
                    final pct = total > 0
                        ? (entry.value / total * 100).toStringAsFixed(0)
                        : '0';
                    return PieChartSectionData(
                      color: colors[i % colors.length],
                      value: entry.value.toDouble(),
                      title: '${entry.key}\n$pct%',
                      radius: 55,
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Legend
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: List.generate(entries.length, (i) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${entries[i].key} (${entries[i].value})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    final totalReqs = stats?['totalRequests'] ?? 0;
    final openReqs = stats?['openRequests'] ?? 0;
    final completed = stats?['completedDonations'] ?? 0;
    final pending = stats?['pendingOffers'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _SummaryRow(
              icon: Icons.format_list_numbered,
              label: 'Total Requests Created',
              value: '$totalReqs',
              color: Colors.blue,
            ),
            const Divider(height: 24),
            _SummaryRow(
              icon: Icons.pending_actions,
              label: 'Requests Still Open',
              value: '$openReqs',
              color: Colors.red,
            ),
            const Divider(height: 24),
            _SummaryRow(
              icon: Icons.check_circle_outline,
              label: 'Donations Completed',
              value: '$completed',
              color: Colors.green,
            ),
            const Divider(height: 24),
            _SummaryRow(
              icon: Icons.hourglass_bottom,
              label: 'Donations Awaiting Review',
              value: '$pending',
              color: Colors.orange,
            ),
          ],
        ),
      ),
    );
  }
}

// --- REUSABLES ---

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isLoading;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMedium),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
