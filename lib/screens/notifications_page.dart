import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import 'submit_donation_page.dart';

class NotificationsPage extends StatefulWidget {
  final VoidCallback? onBack;

  const NotificationsPage({super.key, this.onBack});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      return const Center(child: Text('Not logged in'));
    }

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('Notifications'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: () =>
                _firestoreService.markAllNotificationsAsRead(userId),
            icon: const Icon(Icons.done_all, size: 18, color: Colors.white),
            label: const Text(
              'Mark all read',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header removed (moved to App bar)

          // Notification list
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.getUserNotifications(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final notifications = snapshot.data ?? [];
                if (notifications.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          size: 64,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No notifications yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You\'ll be notified when new blood requests appear.',
                          style: TextStyle(color: AppColors.textHint),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingLarge,
                  ),
                  itemCount: notifications.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    final isRead = notif['isRead'] as bool? ?? false;
                    final type = notif['type'] as String? ?? 'system';
                    final createdAt = notif['createdAt'] as Timestamp?;
                    final timeText = createdAt != null
                        ? _formatTime(createdAt.toDate())
                        : '';

                    return Material(
                      color: isRead
                          ? Colors.transparent
                          : AppColors.primary.withValues(alpha: 0.04),
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: _getTypeColor(
                                type,
                              ).withValues(alpha: 0.1),
                              child: Icon(
                                _getTypeIcon(type),
                                color: _getTypeColor(type),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              notif['title'] ?? 'Notification',
                              style: TextStyle(
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  notif['body'] ?? '',
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              if (!isRead) {
                                _firestoreService.markNotificationRead(
                                  notif['id'],
                                );
                              }
                            },
                          ),
                          if ((type == 'blood_request' ||
                                  type == 'donor_request') &&
                              !isRead)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
                              child: Row(
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _handleReject(notif),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.textSecondary,
                                      side: BorderSide(
                                        color: AppColors.textHint,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                    child: const Text('Decline'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton(
                                    onPressed: () => _handleAccept(notif),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                    child: const Text('Accept & Donate'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handleAccept(Map<String, dynamic> notif) {
    // Mark as read first
    _firestoreService.markNotificationRead(notif['id']);

    final type = notif['type'] as String;
    final referenceId = notif['referenceId'] as String?;

    if (type == 'blood_request') {
      // Navigate to donation page linked to this request
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SubmitDonationPage(requestId: referenceId),
        ),
      );
    } else if (type == 'donor_request') {
      // For donor request, we treat it similarly as we pass the ID to track it
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SubmitDonationPage(requestId: referenceId),
        ),
      );
    }
  }

  void _handleReject(Map<String, dynamic> notif) {
    _firestoreService.markNotificationRead(notif['id']);

    final type = notif['type'] as String;
    final referenceId = notif['referenceId'] as String?;

    if (type == 'donor_request' && referenceId != null) {
      // Update the actual request status to rejected
      _firestoreService.updateDonorRequestStatus(referenceId, 'rejected');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Request declined')));
    } else {
      // Just dismiss
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Notification dismissed')));
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'blood_request':
        return Icons.bloodtype;
      case 'donation_approved':
        return Icons.check_circle;
      case 'emergency':
      case 'donor_request':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'blood_request':
        return AppColors.primary;
      case 'donation_approved':
        return AppColors.success;
      case 'emergency':
        return Colors.red;
      default:
        return AppColors.info;
    }
  }
}
