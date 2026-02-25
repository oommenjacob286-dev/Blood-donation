class BloodCompatibility {
  // Map of who can receive from whom
  static const Map<String, List<String>> _canReceiveFrom = {
    'A+': ['A+', 'A-', 'O+', 'O-'],
    'A-': ['A-', 'O-'],
    'B+': ['B+', 'B-', 'O+', 'O-'],
    'B-': ['B-', 'O-'],
    'AB+': [
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
      'O+',
      'O-',
    ], // Universal recipient
    'AB-': ['A-', 'B-', 'AB-', 'O-'],
    'O+': ['O+', 'O-'],
    'O-': ['O-'], // Universal donor
  };

  // Map of who can donate to whom
  static const Map<String, List<String>> _canDonateTo = {
    'A+': ['A+', 'AB+'],
    'A-': ['A+', 'A-', 'AB+', 'AB-'],
    'B+': ['B+', 'AB+'],
    'B-': ['B+', 'B-', 'AB+', 'AB-'],
    'AB+': ['AB+'],
    'AB-': ['AB+', 'AB-'],
    'O+': ['A+', 'B+', 'AB+', 'O+'],
    'O-': ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'], // Universal donor
  };

  /// Returns true if a donor with [donorGroup] can donate to a recipient with [recipientGroup]
  static bool isCompatible(String donorGroup, String recipientGroup) {
    final compatibleRecipients = _canDonateTo[donorGroup];
    if (compatibleRecipients == null) return false;
    return compatibleRecipients.contains(recipientGroup);
  }

  /// Returns a list of blood groups that a person with [bloodGroup] can receive from
  static List<String> getCompatibleDonors(String bloodGroup) {
    return _canReceiveFrom[bloodGroup] ?? [];
  }

  /// Returns a list of blood groups that a person with [bloodGroup] can donate to
  static List<String> getCompatibleRecipients(String bloodGroup) {
    return _canDonateTo[bloodGroup] ?? [];
  }

  /// Returns a friendly description of the compatibility for a donor
  static String getDonorCompatibilitySummary(String bloodGroup) {
    if (bloodGroup == 'O-') return 'Universal Donor: You can save anyone!';
    if (bloodGroup == 'AB+') return 'Rare Group: You can give to AB+ patients.';

    final count = getCompatibleRecipients(bloodGroup).length;
    return 'Your blood is compatible with $count blood types.';
  }
}
