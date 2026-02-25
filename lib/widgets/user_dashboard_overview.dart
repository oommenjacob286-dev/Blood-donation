import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/app_theme.dart';
import '../utils/eligibility_checker.dart';
import '../widgets/donor_rank_badge.dart';
import '../services/firestore_service.dart';
import '../models/blood_request_model.dart';
import '../screens/requests_feed_page.dart';
import '../screens/create_request_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserDashboardOverview extends StatelessWidget {
  final Map<String, dynamic>? userData;
  final bool isLoading;
  final Function(int)? onNavigate;

  const UserDashboardOverview({
    super.key,
    this.userData,
    this.isLoading = false,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final lastDonationDate = userData?['lastDonationDate'] is Timestamp
        ? (userData!['lastDonationDate'] as Timestamp).toDate()
        : (userData?['lastDonationDate'] != null
              ? DateTime.parse(userData!['lastDonationDate'])
              : null);
    final isEligible = EligibilityChecker.isEligible(lastDonationDate);
    final totalDonations = userData?['totalDonations'] ?? 0;
    final bloodGroup = userData?['bloodGroup'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWelcomeHeader(),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildSOSButton(context),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildStatsRow(
            bloodGroup,
            totalDonations,
            isEligible,
            lastDonationDate,
          ),
          const SizedBox(height: AppConstants.spacingLarge),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildDonationHistory()),
              const SizedBox(width: AppConstants.spacingLarge),
              Expanded(flex: 1, child: _buildDonorRank(totalDonations)),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildSectionTitle('Quick Actions'),
          const SizedBox(height: AppConstants.spacingMedium),
          _buildQuickActions(context),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildRecentRequestsSection(context, bloodGroup),
          const SizedBox(height: AppConstants.spacingLarge),
          _buildAllRequestsSection(context, bloodGroup),
        ],
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello, ${userData?['name'] ?? 'Hero'}!',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Thank you for being a life saver',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSOSButton(BuildContext context) {
    return InkWell(
      onTap: () {
        // High visibility navigation to create request page
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreateRequestPage()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF416C).withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.flash_on, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 20),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SOS - EMERGENCY REQUEST',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    'Tap for immediate assistance',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white70,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(
    String? bloodGroup,
    int totalDonations,
    bool isEligible,
    DateTime? lastDonationDate,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Blood Group',
            bloodGroup ?? 'N/A',
            Icons.bloodtype,
            AppColors.primary,
          ),
        ),
        const SizedBox(width: AppConstants.spacingMedium),
        Expanded(
          child: _buildStatCard(
            'Total Donations',
            totalDonations.toString(),
            Icons.favorite,
            AppColors.accent,
          ),
        ),
        const SizedBox(width: AppConstants.spacingMedium),
        Expanded(child: _buildEligibilityCard(isEligible, lastDonationDate)),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEligibilityCard(bool isEligible, DateTime? lastDonationDate) {
    final color = isEligible ? AppColors.success : AppColors.warning;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isEligible ? Icons.check_circle_outline : Icons.access_time,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEligible ? 'Eligible' : 'Check Date',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              EligibilityChecker.getEligibilityMessage(lastDonationDate),
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationHistory() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Donation Impact',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 10,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const titles = [
                            'Jan',
                            'Feb',
                            'Mar',
                            'Apr',
                            'May',
                            'Jun',
                          ];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              titles[value.toInt() % titles.length],
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    BarChartGroupData(
                      x: 0,
                      barRods: [
                        BarChartRodData(
                          toY: 2,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 1,
                      barRods: [
                        BarChartRodData(
                          toY: 5,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 2,
                      barRods: [
                        BarChartRodData(
                          toY: 3,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 3,
                      barRods: [
                        BarChartRodData(
                          toY: 8,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 4,
                      barRods: [
                        BarChartRodData(
                          toY: 4,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 5,
                      barRods: [
                        BarChartRodData(
                          toY: 6,
                          color: AppColors.primary,
                          width: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonorRank(int totalDonations) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          children: [
            const Text(
              'Your Rank',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            DonorRankBadge(totalDonations: totalDonations),
            const SizedBox(height: 20),
            const Text(
              'Keep saving lives to level up!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            context,
            Icons.inventory_2_outlined,
            'Bank',
            AppColors.primary,
            '/blood-bank',
          ),
        ),
        const SizedBox(width: AppConstants.spacingMedium),
        Expanded(
          child: _buildActionButton(
            context,
            Icons.search,
            'Find',
            AppColors.success,
            '/find-donors',
          ),
        ),
        const SizedBox(width: AppConstants.spacingMedium),
        Expanded(
          child: _buildActionButton(
            context,
            Icons.favorite_outline,
            'Impact',
            AppColors.info,
            '/my-donations',
          ),
        ),
        const SizedBox(width: AppConstants.spacingMedium),
        Expanded(
          child: _buildActionButton(
            context,
            Icons.person_outline,
            'Profile',
            AppColors.accent,
            '/profile',
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    String route,
  ) {
    return InkWell(
      onTap: () {
        if (onNavigate != null) {
          if (route == '/find-donors')
            onNavigate!(2);
          else if (route == '/my-donations')
            onNavigate!(3);
          else if (route == '/blood-bank')
            onNavigate!(4);
          else if (route == '/profile')
            onNavigate!(5);
        }
      },
      child: Card(
        color: color.withOpacity(0.05),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withOpacity(0.1)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentRequestsSection(
    BuildContext context,
    String? userBloodGroup,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('Recent Requests'),
            TextButton(
              onPressed: () => onNavigate?.call(1),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingSmall),
        StreamBuilder<List<BloodRequest>>(
          stream: FirestoreService().getBloodRequests(),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final requests = snapshot.data!.take(3).toList();
            if (requests.isEmpty)
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No active requests.'),
                ),
              );

            return Column(
              children: requests
                  .map(
                    (req) => RequestsFeedPage.buildRequestCard(
                      context,
                      req,
                      currentUserBloodGroup: userBloodGroup,
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAllRequestsSection(
    BuildContext context,
    String? userBloodGroup,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('All Active Requests'),
            TextButton(
              onPressed: () => onNavigate?.call(1),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingSmall),
        StreamBuilder<List<BloodRequest>>(
          stream: FirestoreService().getBloodRequests(),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final requests = snapshot.data!.take(5).toList();
            if (requests.isEmpty)
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No active requests from others right now.'),
                ),
              );

            return Column(
              children: requests
                  .map(
                    (req) => RequestsFeedPage.buildRequestCard(
                      context,
                      req,
                      currentUserBloodGroup: userBloodGroup,
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    );
  }
}
