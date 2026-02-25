import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/blood_request_model.dart';
import '../models/donation_offer_model.dart';
import '../models/user_model.dart';
import '../utils/app_theme.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_top_nav.dart';
import '../widgets/dashboard_overview.dart';
import '../widgets/admin_data_table.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _firestoreService = FirestoreService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedIndex = 0;
  Map<String, dynamic>? _stats;
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _firestoreService.getSystemStats();
      setState(() {
        _stats = stats;
        _isLoadingStats = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingStats = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: !ResponsiveLayout.isDesktop(context)
          ? AdminSidebar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
                Navigator.pop(context);
              },
            )
          : null,
      body: ResponsiveLayout(
        mobile: _buildContent(),
        tablet: _buildContent(),
        desktop: Row(
          children: [
            AdminSidebar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
            ),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    String title;
    switch (_selectedIndex) {
      case 0:
        title = 'Dashboard';
        break;
      case 1:
        title = 'Donors';
        break;
      case 2:
        title = 'Requests';
        break;
      case 3:
        title = 'Donations';
        break;
      case 4:
        title = 'Inventory';
        break;
      case 5:
        title = 'Hospitals';
        break;
      case 6:
        title = 'Notifications';
        break;
      case 7:
        title = 'Reports';
        break;
      case 8:
        title = 'Admins';
        break;
      case 9:
        title = 'Settings';
        break;
      default:
        title = 'Admin Panel';
    }

    return Column(
      children: [
        AdminTopNav(
          title: title,
          onMenuPressed: !ResponsiveLayout.isDesktop(context)
              ? () => _scaffoldKey.currentState?.openDrawer()
              : null,
          onNotificationPressed: () {
            setState(() => _selectedIndex = 6);
          },
        ),
        Expanded(child: _buildCurrentSection()),
      ],
    );
  }

  Widget _buildCurrentSection() {
    switch (_selectedIndex) {
      case 0:
        return DashboardOverview(stats: _stats, isLoading: _isLoadingStats);
      case 1:
        return _UsersTab(firestoreService: _firestoreService);
      case 2:
        return _RequestsTab(firestoreService: _firestoreService);
      case 3:
        return _DonationsTab(firestoreService: _firestoreService);
      case 4:
        return _InventoryTab(firestoreService: _firestoreService);
      case 5:
        return _HospitalsTab(firestoreService: _firestoreService);
      case 6:
        return _NotificationsTab();
      case 7:
        return _ReportsTab(stats: _stats);
      case 8:
        return _AdminsTab(firestoreService: _firestoreService);
      case 9:
        return _SettingsTab();
      default:
        return const Center(child: Text('Section not found'));
    }
  }
}

// --- REQUESTS TAB ---
class _RequestsTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _RequestsTab({required this.firestoreService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BloodRequest>>(
      stream: firestoreService.getBloodRequests(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        var requests = snapshot.data!;

        // Sort: Pending first, then by date descending
        requests.sort((a, b) {
          if (a.status == 'pending' && b.status != 'pending') return -1;
          if (a.status != 'pending' && b.status == 'pending') return 1;
          return b.createdAt.compareTo(a.createdAt);
        });

        return Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: AdminDataTable(
            title: 'Blood Requests',
            columns: const [
              'Patient',
              'Group',
              'Hospital',
              'Status',
              'Date',
              'Action',
            ],
            rows: requests
                .map(
                  (req) => DataRow(
                    cells: [
                      DataCell(
                        Text(
                          req.patientName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(_badge(req.bloodGroup)),
                      DataCell(Text(req.hospital)),
                      DataCell(_statusChip(req.status)),
                      DataCell(Text(req.createdAt.toString().split(' ')[0])),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (req.status == 'pending')
                              IconButton(
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                ),
                                tooltip: 'Approve Request',
                                onPressed: () => _confirmApprove(context, req),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.error,
                                size: 20,
                              ),
                              tooltip: 'Delete Request',
                              onPressed: () => _confirmDelete(context, req),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
            onSearch: (q) {},
          ),
        );
      },
    );
  }

  Widget _badge(String bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      bg,
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _statusChip(String status) {
    Color color;
    switch (status) {
      case 'open':
        color = AppColors.success;
        break;
      case 'pending':
        color = AppColors.warning;
        break;
      case 'closed':
        color = AppColors.textSecondary;
        break;
      default:
        color = AppColors.error;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _confirmApprove(BuildContext context, BloodRequest request) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Request'),
        content: Text(
          'Approve request for ${request.patientName}? This will notify all relevant donors.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await firestoreService.updateBloodRequestStatus(
                request.requestId,
                'open',
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Request approved and donors notified'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text(
              'Approve',
              style: TextStyle(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, BloodRequest request) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Request'),
        content: Text('Delete request for ${request.patientName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await firestoreService.deleteBloodRequest(request.requestId);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ... existing code ...

// --- USERS TAB ---
class _UsersTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _UsersTab({required this.firestoreService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.getUsers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!;
        return Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: AdminDataTable(
            title: 'User Directory',
            columns: const ['Name', 'Email', 'Role', 'Blood Group', 'Action'],
            rows: users
                .map(
                  (user) => DataRow(
                    cells: [
                      DataCell(
                        Text(
                          user.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(Text(user.email)),
                      DataCell(_roleChip(user.role)),
                      DataCell(Text(user.bloodGroup ?? 'N/A')),
                      DataCell(
                        PopupMenuButton<String>(
                          onSelected: (role) =>
                              firestoreService.updateUserRole(user.uid, role),
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'user',
                              child: Text('User'),
                            ),
                            const PopupMenuItem(
                              value: 'admin',
                              child: Text('Admin'),
                            ),
                          ],
                          icon: const Icon(Icons.more_vert, size: 20),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
            onSearch: (q) {},
          ),
        );
      },
    );
  }

  Widget _roleChip(String role) {
    final isAdmin = role.toLowerCase() == 'admin';
    final color = isAdmin ? AppColors.primary : AppColors.info;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// --- DONATIONS TAB ---
class _DonationsTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _DonationsTab({required this.firestoreService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DonationOffer>>(
      stream: firestoreService.getDonationOffers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final offers = snapshot.data!;
        return Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: AdminDataTable(
            title: 'Donation Offers',
            columns: const [
              'Donor',
              'Group',
              'Hospital',
              'City',
              'Status',
              'Date',
              'Action',
            ],
            rows: offers
                .map(
                  (offer) => DataRow(
                    cells: [
                      DataCell(
                        Text(
                          offer.donorName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(_badge(offer.bloodGroup)),
                      DataCell(
                        Text(offer.hospital.isNotEmpty ? offer.hospital : '—'),
                      ),
                      DataCell(Text(offer.city)),
                      DataCell(_statusChip(offer.status)),
                      DataCell(Text(offer.createdAt.toString().split(' ')[0])),
                      DataCell(
                        offer.status == 'pending'
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: 30,
                                    child: ElevatedButton.icon(
                                      onPressed: () => firestoreService
                                          .updateDonationOfferStatus(
                                            offer.id,
                                            'approved',
                                          ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.success,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.check, size: 14),
                                      label: const Text(
                                        'Approve',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  SizedBox(
                                    height: 30,
                                    child: OutlinedButton.icon(
                                      onPressed: () => firestoreService
                                          .updateDonationOfferStatus(
                                            offer.id,
                                            'rejected',
                                          ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        side: BorderSide(
                                          color: AppColors.error,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.close, size: 14),
                                      label: const Text(
                                        'Reject',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : PopupMenuButton<String>(
                                onSelected: (s) => firestoreService
                                    .updateDonationOfferStatus(offer.id, s),
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'pending',
                                    child: Text('Revert to Pending'),
                                  ),
                                  if (offer.status != 'approved')
                                    const PopupMenuItem(
                                      value: 'approved',
                                      child: Text('Approve'),
                                    ),
                                  if (offer.status != 'rejected')
                                    const PopupMenuItem(
                                      value: 'rejected',
                                      child: Text('Reject'),
                                    ),
                                ],
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.more_vert, size: 18),
                                    SizedBox(width: 4),
                                    Text(
                                      'Change',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
                )
                .toList(),
            onSearch: (q) {},
          ),
        );
      },
    );
  }

  Widget _badge(String bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      bg,
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _statusChip(String status) {
    final color = status == 'approved'
        ? AppColors.success
        : status == 'rejected'
        ? AppColors.error
        : status == 'assigned'
        ? AppColors.info
        : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// --- INVENTORY TAB ---
class _InventoryTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _InventoryTab({required this.firestoreService});
  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.getUsers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!;
        final Map<String, int> available = {};
        final Map<String, int> total = {};
        for (var bg in _bloodGroups) {
          final matching = users.where((u) => u.bloodGroup == bg);
          total[bg] = matching.length;
          available[bg] = matching.where((u) => u.isAvailable).length;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Blood Group Inventory',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Available donors per blood group from registered users',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.3,
                children: _bloodGroups.map((bg) {
                  final avail = available[bg] ?? 0;
                  final tot = total[bg] ?? 0;
                  final isLow = avail < 2;
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isLow
                          ? const BorderSide(color: Colors.red, width: 2)
                          : BorderSide.none,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            bg,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$avail available',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isLow ? Colors.red : Colors.green,
                            ),
                          ),
                          Text(
                            '$tot total registered',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (isLow) ...[
                            const SizedBox(height: 4),
                            const Text(
                              '⚠️ LOW STOCK',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

// --- HOSPITALS TAB ---
class _HospitalsTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _HospitalsTab({required this.firestoreService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BloodRequest>>(
      stream: firestoreService.getBloodRequests(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final requests = snapshot.data!;
        final Map<String, List<BloodRequest>> byHospital = {};
        for (var req in requests) {
          byHospital.putIfAbsent(req.hospital, () => []).add(req);
        }
        final hospitals = byHospital.entries.toList()
          ..sort((a, b) => b.value.length.compareTo(a.value.length));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hospitals',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${hospitals.length} hospitals with blood requests',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              ...hospitals.map((entry) {
                final openCount = entry.value
                    .where((r) => r.status == 'open')
                    .length;
                final emergencyCount = entry.value
                    .where((r) => r.isEmergency)
                    .length;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.local_hospital,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '$openCount open • ${entry.value.length} total',
                    ),
                    trailing: emergencyCount > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$emergencyCount 🚨',
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          )
                        : null,
                  ),
                );
              }),
              if (hospitals.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text(
                      'No hospital data yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// --- NOTIFICATIONS TAB ---
class _NotificationsTab extends StatelessWidget {
  const _NotificationsTab();

  @override
  Widget build(BuildContext context) {
    // We get the current user ID to show THEIR notifications
    // Assuming AuthService().currentUser is available or passed down.
    // Since this is inside a StatelessWidget, we can instantiated it or use a provider.
    // For now, let's instantiate it as it's a singleton-like service usage in this file.
    final currentUser = AuthService().currentUser;
    if (currentUser == null) {
      return const Center(child: Text('Please log in to see notifications'));
    }

    final firestoreService = FirestoreService();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your recent alerts and messages',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => firestoreService.markAllNotificationsAsRead(
                  currentUser.uid,
                ),
                icon: const Icon(Icons.done_all),
                label: const Text('Mark all read'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          StreamBuilder<List<Map<String, dynamic>>>(
            stream: firestoreService.getUserNotifications(currentUser.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text("No notifications")),
                  ),
                );
              }

              return Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.length,
                  separatorBuilder: (ctx, i) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final data = snapshot.data![i];
                    final type = data['type'] ?? 'system';
                    final title = data['title'] ?? 'Notification';
                    final body = data['body'] ?? '';
                    final isRead = data['isRead'] ?? false;
                    final time = (data['createdAt'] as Timestamp?)?.toDate();

                    IconData icon;
                    Color color;

                    switch (type) {
                      case 'blood_request':
                        icon = Icons.bloodtype;
                        color = AppColors.primary;
                        break;
                      case 'donation_approved':
                        icon = Icons.check_circle;
                        color = AppColors.success;
                        break;
                      default:
                        icon = Icons.notifications;
                        color = AppColors.info;
                    }

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.1),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      title: Text(
                        title,
                        style: TextStyle(
                          fontWeight: isRead
                              ? FontWeight.normal
                              : FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(body),
                          if (time != null)
                            Text(
                              "${time.day}/${time.month} ${time.hour}:${time.minute}",
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textHint,
                              ),
                            ),
                        ],
                      ),
                      trailing: !isRead
                          ? Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                    );
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 24),
          const Text(
            'Broadcast Message',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Notification Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Message Body',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Push notification integration coming soon'),
                  backgroundColor: AppColors.info,
                ),
              );
            },
            icon: const Icon(Icons.send),
            label: const Text('Send to All Users'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// --- REPORTS TAB ---
class _ReportsTab extends StatelessWidget {
  final Map<String, dynamic>? stats;
  const _ReportsTab({this.stats});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reports & Analytics',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'System performance summary',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'System Performance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  _Metric(
                    'Total Registered Users',
                    '${stats?['totalUsers'] ?? 0}',
                  ),
                  _Metric('Active Donors', '${stats?['activeDonors'] ?? 0}'),
                  _Metric(
                    'Blood Requests Created',
                    '${stats?['totalRequests'] ?? 0}',
                  ),
                  _Metric('Open Requests', '${stats?['openRequests'] ?? 0}'),
                  _Metric(
                    'Donations Completed',
                    '${stats?['completedDonations'] ?? 0}',
                  ),
                  _Metric(
                    'Emergency Requests',
                    '${stats?['emergencyRequests'] ?? 0}',
                  ),
                  _Metric('Pending Offers', '${stats?['pendingOffers'] ?? 0}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fulfillment Rate',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (_) {
                      final total = (stats?['totalRequests'] ?? 0) as int;
                      final completed =
                          (stats?['completedDonations'] ?? 0) as int;
                      final rate = total > 0 ? (completed / total * 100) : 0.0;
                      return Column(
                        children: [
                          LinearProgressIndicator(
                            value: total > 0 ? completed / total : 0,
                            backgroundColor: Colors.grey.shade200,
                            color: rate > 50 ? Colors.green : Colors.orange,
                            minHeight: 12,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${rate.toStringAsFixed(1)}% of requests fulfilled',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// --- ADMINS TAB ---
class _AdminsTab extends StatelessWidget {
  final FirestoreService firestoreService;
  const _AdminsTab({required this.firestoreService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.getUsers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final admins = snapshot.data!.where((u) => u.role == 'admin').toList();
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Management',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Manage administrator accounts',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(
                      '${admins.length} Admin(s)',
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ...admins.map(
                (admin) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary,
                      child: Text(
                        admin.name.isNotEmpty
                            ? admin.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      admin.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(admin.email),
                    trailing: PopupMenuButton<String>(
                      onSelected: (val) {
                        if (val == 'demote') {
                          firestoreService.updateUserRole(admin.uid, 'user');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${admin.name} demoted to user'),
                            ),
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'demote',
                          child: Text('Demote to User'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (admins.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text(
                      'No admin accounts found.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// --- SETTINGS TAB ---
// --- SETTINGS TAB ---
class _SettingsTab extends StatefulWidget {
  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  bool _emergencyNotifications = true;
  int _requestExpiryDays = 7;
  int _locationRadiusKm = 50;
  bool _dataPrivacy = false;
  String _themeMode = 'System';

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Configure system preferences',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Emergency Notifications'),
                  subtitle: const Text(
                    'Auto-notify donors for emergency requests',
                  ),
                  value: _emergencyNotifications,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() => _emergencyNotifications = val);
                    _showFeedback(
                      'Emergency notifications ${val ? 'enabled' : 'disabled'}',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Request Expiry'),
                  subtitle: Text(
                    'Default: $_requestExpiryDays days for normal, 24h for emergency',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editRequestExpiry,
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Location Radius'),
                  subtitle: Text(
                    'Match donors within $_locationRadiusKm km by default',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editLocationRadius,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Data Privacy'),
                  subtitle: const Text(
                    'Donor contact info visible to requesters',
                  ),
                  value: _dataPrivacy,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() => _dataPrivacy = val);
                    _showFeedback(
                      'Data privacy ${val ? 'enabled' : 'disabled'}',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Theme'),
                  subtitle: Text('$_themeMode by default'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editTheme,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.info_outline,
                    color: AppColors.primary,
                  ),
                  title: const Text('App Version'),
                  subtitle: const Text('1.0.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.api, color: AppColors.primary),
                  title: const Text('API Status'),
                  subtitle: const Text('Firebase Firestore connected'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'ONLINE',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _editRequestExpiry() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Expiry Days'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [3, 5, 7, 14, 30]
              .map(
                (days) => RadioListTile<int>(
                  title: Text('$days days'),
                  value: days,
                  groupValue: _requestExpiryDays,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _requestExpiryDays = val);
                      Navigator.pop(ctx);
                      _showFeedback('Expiry set to $val days');
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _editLocationRadius() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Radius'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [10, 25, 50, 100]
              .map(
                (km) => RadioListTile<int>(
                  title: Text('$km km'),
                  value: km,
                  groupValue: _locationRadiusKm,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _locationRadiusKm = val);
                      Navigator.pop(ctx);
                      _showFeedback('Radius set to $km km');
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _editTheme() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['System', 'Light', 'Dark']
              .map(
                (mode) => RadioListTile<String>(
                  title: Text(mode),
                  value: mode,
                  groupValue: _themeMode,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _themeMode = val);
                      Navigator.pop(ctx);
                      _showFeedback('Theme set to $val');
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
