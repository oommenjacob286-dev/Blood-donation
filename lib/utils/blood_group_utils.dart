import 'package:flutter/material.dart';

class BloodGroupUtils {
  // List of all valid blood groups
  static const List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  // Blood group compatibility map (who can donate to whom)
  static const Map<String, List<String>> donationCompatibility = {
    'A+': ['A+', 'AB+'],
    'A-': ['A+', 'A-', 'AB+', 'AB-'],
    'B+': ['B+', 'AB+'],
    'B-': ['B+', 'B-', 'AB+', 'AB-'],
    'AB+': ['AB+'],
    'AB-': ['AB+', 'AB-'],
    'O+': ['A+', 'B+', 'AB+', 'O+'],
    'O-': ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'], // Universal donor
  };

  // Check if a blood group can donate to another
  static bool canDonate(String donorBloodGroup, String recipientBloodGroup) {
    return donationCompatibility[donorBloodGroup]?.contains(recipientBloodGroup) ?? false;
  }

  // Get list of blood groups that can donate to a specific blood group
  static List<String> getCompatibleDonors(String recipientBloodGroup) {
    return bloodGroups
        .where((bg) => canDonate(bg, recipientBloodGroup))
        .toList();
  }

  // Get blood group icon/emoji
  static String getBloodGroupIcon(String bloodGroup) {
    return '🩸';
  }

  // Get urgency color
  static Color getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'critical':
        return Colors.red.shade700;
      case 'high':
        return Colors.orange.shade700;
      case 'medium':
        return Colors.yellow.shade700;
      case 'low':
        return Colors.green.shade700;
      default:
        return Colors.grey;
    }
  }

  // Format blood group for display
  static String formatBloodGroup(String? bloodGroup) {
    return bloodGroup ?? 'Not Set';
  }
}
