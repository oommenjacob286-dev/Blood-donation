import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import 'profile_page.dart';
import 'find_donors_page.dart';
import 'requests_feed_page.dart';
import 'my_donations_page.dart';
import 'my_requests_page.dart';
import 'blood_bank_page.dart';
import 'notifications_page.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/admin_top_nav.dart';
import '../widgets/user_sidebar.dart';
import '../widgets/user_dashboard_overview.dart';
import '../widgets/emergency_alert_banner.dart';
import '../models/blood_request_model.dart';
import '../services/push_notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedIndex = 0;

  Stream<Map<String, dynamic>?> get _userStream {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firestoreService
        .streamUserDocument(uid)
        .map((doc) => doc.exists ? doc.data() as Map<String, dynamic>? : null);
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: !ResponsiveLayout.isDesktop(context)
          ? StreamBuilder<Map<String, dynamic>?>(
              stream: _userStream,
              builder: (context, snap) => UserSidebar(
                selectedIndex: _selectedIndex,
                userData: snap.data,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                  Navigator.pop(context);
                },
              ),
            )
          : null,
      body: ResponsiveLayout(
        mobile: _buildMainContent(),
        tablet: _buildMainContent(),
        desktop: StreamBuilder<Map<String, dynamic>?>(
          stream: _userStream,
          builder: (context, snap) => Row(
            children: [
              UserSidebar(
                selectedIndex: _selectedIndex,
                userData: snap.data,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
              ),
              Expanded(child: _buildMainContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    // Only show AdminTopNav on Dashboard (Index 0)
    // Other pages have their own AppBars with Back buttons
    if (_selectedIndex == 0) {
      return Column(
        children: [
          AdminTopNav(
            title: 'Dashboard',
            onMenuPressed: !ResponsiveLayout.isDesktop(context)
                ? () => _scaffoldKey.currentState?.openDrawer()
                : null,
            onNotificationPressed: () {
              setState(() => _selectedIndex = 6);
            },
          ),
          StreamBuilder<List<BloodRequest>>(
            stream: _firestoreService.getBloodRequests(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final emergencyRequests = snapshot.data!
                    .where((r) => r.isEmergency)
                    .toList();
                final displayRequest = emergencyRequests.isNotEmpty
                    ? emergencyRequests.first
                    : snapshot.data!
                          .where((r) => r.urgency.toLowerCase() == 'critical')
                          .firstOrNull;
                if (displayRequest != null) {
                  return EmergencyAlertBanner(
                    request: displayRequest,
                    onTap: () => setState(() => _selectedIndex = 1),
                  );
                }
              }
              return const SizedBox.shrink();
            },
          ),
          // Live user data stream feeds the three stat boxes
          Expanded(
            child: StreamBuilder<Map<String, dynamic>?>(
              stream: _userStream,
              builder: (context, userSnap) {
                return UserDashboardOverview(
                  userData: userSnap.data,
                  isLoading:
                      userSnap.connectionState == ConnectionState.waiting,
                  onNavigate: (index) {
                    setState(() => _selectedIndex = index);
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    // specific pages
    return _buildCurrentSection();
  }

  Widget _buildCurrentSection() {
    final VoidCallback onBack = () => setState(() => _selectedIndex = 0);

    switch (_selectedIndex) {
      // 0 is handled in _buildMainContent
      case 1:
        return RequestsFeedPage(onBack: onBack);
      case 2:
        return FindDonorsPage(onBack: onBack);
      case 3:
        return MyDonationsPage(onBack: onBack);
      case 4:
        return BloodBankPage(onBack: onBack);
      case 5:
        return ProfilePage(onBack: onBack);
      case 6:
        return NotificationsPage(onBack: onBack);
      case 8:
        return MyRequestsPage(onBack: onBack);
      case 7:
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack,
            ),
            title: const Text('Settings'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.construction, size: 64, color: AppColors.textHint),
                const SizedBox(height: 16),
                Text(
                  'Coming Soon',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('We are working hard to bring this feature to you.'),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await PushNotificationService().showTestNotification();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Notification sent! Check your status bar.',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to send notification: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Test Notification'),
                ),
              ],
            ),
          ),
        );
      default:
        return Container();
    }
  }
}
