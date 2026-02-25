import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/blood_request_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import '../utils/blood_group_utils.dart';
import '../utils/eligibility_checker.dart';
import '../utils/blood_compatibility.dart';
import '../widgets/pulsing_glow.dart';
import '../widgets/heartbeat_loader.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/donation_offer_model.dart';
import 'submit_donation_page.dart';

class RequestsFeedPage extends StatefulWidget {
  final VoidCallback? onBack;

  const RequestsFeedPage({super.key, this.onBack});

  @override
  State<RequestsFeedPage> createState() => _RequestsFeedPageState();

  static Widget buildRequestCard(
    BuildContext context,
    BloodRequest request, {
    String? currentUserBloodGroup,
  }) {
    return _RequestCard(
      request: request,
      currentUserBloodGroup: currentUserBloodGroup,
    );
  }
}

class _RequestsFeedPageState extends State<RequestsFeedPage> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  String? _selectedBloodGroupFilter;
  String? _currentUserBloodGroup;

  @override
  void initState() {
    super.initState();
    _loadUserBloodGroup();
  }

  Future<void> _loadUserBloodGroup() async {
    final user = _authService.currentUser;
    if (user != null) {
      final doc = await _firestoreService.getUserDocument(user.uid);
      if (doc != null && mounted) {
        setState(() {
          _currentUserBloodGroup = doc['bloodGroup'];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('Blood Requests'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedBloodGroupFilter = value == 'all' ? null : value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'all',
                child: Text('All Blood Groups'),
              ),
              const PopupMenuDivider(),
              ...BloodGroupUtils.bloodGroups.map((group) {
                return PopupMenuItem(value: group, child: Text(group));
              }),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<BloodRequest>>(
        stream: _selectedBloodGroupFilter == null
            ? _firestoreService.getBloodRequests()
            : _firestoreService.getBloodRequestsByBloodGroup(
                _selectedBloodGroupFilter!,
              ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: HeartbeatLoader(size: 60));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Firestore Error',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Note: If the error mentions a missing index, please follow the link in the console to create it.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  SizedBox(height: AppConstants.spacingMedium),
                  Text(
                    'No active blood requests',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(AppConstants.spacingMedium),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              return RequestsFeedPage.buildRequestCard(
                context,
                requests[index],
                currentUserBloodGroup: _currentUserBloodGroup,
              );
            },
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final BloodRequest request;
  final String? currentUserBloodGroup;

  const _RequestCard({required this.request, this.currentUserBloodGroup});

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }
    return DateFormat('MMM dd').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final urgencyColor = request.isEmergency
        ? Colors.red
        : BloodGroupUtils.getUrgencyColor(request.urgency);
    final isCritical =
        request.urgency.toLowerCase() == 'critical' || request.isEmergency;
    final isCompatible =
        currentUserBloodGroup != null &&
        BloodCompatibility.isCompatible(
          currentUserBloodGroup!,
          request.bloodGroup,
        );

    Widget cardContent = Card(
      margin: EdgeInsets.only(bottom: AppConstants.spacingMedium),
      elevation: AppConstants.elevationMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        side: BorderSide(color: urgencyColor.withValues(alpha: 0.3), width: 2),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RequestDetailsPage(request: request),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  // Blood Group Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      request.bloodGroup,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  // Compatible Badge
                  if (isCompatible)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 12,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'COMPATIBLE',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Spacer(),

                  // Urgency Chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: urgencyColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: urgencyColor, width: 1.5),
                    ),
                    child: Text(
                      request.isEmergency
                          ? 'EMERGENCY'
                          : request.urgency.toUpperCase(),
                      style: TextStyle(
                        color: urgencyColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Patient Name
              Text(
                'Patient: ${request.patientName}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: AppConstants.spacingSmall),

              // Units Needed
              Row(
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${request.unitsNeeded} unit${request.unitsNeeded > 1 ? 's' : ''} needed',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
              SizedBox(height: AppConstants.spacingSmall),

              // Location
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${request.hospital}, ${request.city}',
                      style: TextStyle(color: AppColors.textSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Footer
              Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(request.createdAt),
                    style: TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                  const Spacer(),
                  Text(
                    'Tap to view details →',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (isCritical) {
      return PulsingGlow(color: urgencyColor, child: cardContent);
    }

    return cardContent;
  }
}

// Request Details Page
class RequestDetailsPage extends StatefulWidget {
  final BloodRequest request;

  const RequestDetailsPage({super.key, required this.request});

  @override
  State<RequestDetailsPage> createState() => _RequestDetailsPageState();
}

class _RequestDetailsPageState extends State<RequestDetailsPage> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  bool _isLoading = false;
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _authService.currentUser;
    if (user != null) {
      final data = await _firestoreService.getUserDocument(user.uid);
      setState(() => _userData = data);
    }
  }

  Future<void> _offerToDonate() async {
    final user = _authService.currentUser;
    if (user == null) return;

    // Check eligibility
    final rawDate = _userData?['lastDonationDate'];
    DateTime? lastDonationDate;
    if (rawDate != null) {
      if (rawDate is Timestamp) {
        lastDonationDate = rawDate.toDate();
      } else if (rawDate is String) {
        lastDonationDate = DateTime.tryParse(rawDate);
      }
    }

    if (!EligibilityChecker.isEligible(lastDonationDate)) {
      _showNotEligibleDialog(lastDonationDate);
      return;
    }

    // Check if blood group matches
    final userBloodGroup = _userData?['bloodGroup'];
    if (userBloodGroup != null && userBloodGroup != widget.request.bloodGroup) {
      _showBloodGroupMismatchDialog(userBloodGroup);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Reconciled Flow: Navigate to SubmitDonationPage with request context
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SubmitDonationPage(
              requestId: widget.request.requestId,
              targetBloodGroup: widget.request.bloodGroup,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showNotEligibleDialog(DateTime? lastDonationDate) {
    final daysUntil = EligibilityChecker.getDaysUntilEligible(lastDonationDate);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Not Eligible Yet'),
        content: Text(
          'You can donate again in $daysUntil days.\n\nDonors must wait 56 days between donations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showBloodGroupMismatchDialog(String userBloodGroup) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Blood Group Mismatch'),
        content: Text(
          'This request specifically needs ${widget.request.bloodGroup} blood.\n\nYour blood group is $userBloodGroup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urgencyColor = BloodGroupUtils.getUrgencyColor(
      widget.request.urgency,
    );
    final currentUserId = _authService.currentUser?.uid;
    final isOwner = currentUserId == widget.request.createdBy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppConstants.spacingXLarge),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    urgencyColor.withValues(alpha: 0.2),
                    urgencyColor.withValues(alpha: 0.1),
                  ],
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      widget.request.bloodGroup,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingMedium),
                  Text(
                    '${widget.request.unitsNeeded} unit${widget.request.unitsNeeded > 1 ? 's' : ''} needed',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(AppConstants.spacingLarge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(
                    icon: Icons.person,
                    label: 'Patient',
                    value: widget.request.patientName,
                  ),
                  _DetailRow(
                    icon: Icons.local_hospital,
                    label: 'Hospital',
                    value: widget.request.hospital,
                  ),
                  _DetailRow(
                    icon: Icons.location_on,
                    label: 'Location',
                    value: '${widget.request.city}, ${widget.request.state}',
                  ),
                  _DetailRow(
                    icon: Icons.phone,
                    label: 'Contact',
                    value: widget.request.contactPhone,
                  ),
                  _DetailRow(
                    icon: Icons.priority_high,
                    label: 'Urgency',
                    value: widget.request.urgency.toUpperCase(),
                    valueColor: urgencyColor,
                  ),

                  if (widget.request.description != null &&
                      widget.request.description!.isNotEmpty) ...[
                    SizedBox(height: AppConstants.spacingLarge),
                    Text(
                      'Additional Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingSmall),
                    Text(
                      widget.request.description!,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],

                  SizedBox(height: AppConstants.spacingXLarge),

                  // ── Donor Responses (visible to request owner) ──
                  if (isOwner) _buildDonorResponses(),

                  // ── Donate Button (visible to others) ──
                  if (!isOwner)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _offerToDonate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.all(AppConstants.spacingLarge),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusMedium,
                            ),
                          ),
                        ),
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: HeartbeatLoader(
                                  size: 20,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.favorite),
                        label: Text(
                          _isLoading ? 'Processing...' : 'Donate Now',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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

  Widget _buildDonorResponses() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.people, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            const Text(
              'Donor Responses',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<DonationOffer>>(
          stream: _firestoreService.getOffersForRequest(
            widget.request.requestId,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final offers = snapshot.data ?? [];

            if (offers.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.hourglass_empty,
                      size: 40,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No donors have responded yet',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Donors will appear here once they respond',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: offers.map((offer) => _buildDonorCard(offer)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDonorCard(DonationOffer offer) {
    Color statusColor;
    IconData statusIcon;
    switch (offer.status) {
      case 'approved':
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = AppColors.error;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Donor info row
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(
                    offer.bloodGroup,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.donorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${offer.bloodGroup} • ${offer.city}',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        offer.status.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Contact info
            // Contact info - Show for both pending and approved
            if (offer.status == 'approved' || offer.status == 'pending') ...[
              if (offer.phone.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.phone, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    SelectableText(
                      offer.phone,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
              if (offer.details.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  offer.details,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],

            // Accept / Reject buttons (only for pending offers)
            if (offer.status == 'pending') ...[
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _handleDonorAction(offer.id, 'rejected'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleDonorAction(offer.id, 'approved'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleDonorAction(String offerId, String status) async {
    try {
      await _firestoreService.updateDonationOfferStatus(offerId, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? '✅ Donor accepted! They will be notified.'
                  : '❌ Donor rejected.',
            ),
            backgroundColor: status == 'approved'
                ? AppColors.success
                : AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppConstants.spacingMedium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          SizedBox(width: AppConstants.spacingMedium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: AppColors.textHint),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
