class EligibilityChecker {
  // Minimum days between donations (56 days = 8 weeks)
  static const int minimumDaysBetweenDonations = 56;

  // Check if user is eligible to donate
  static bool isEligible(DateTime? lastDonationDate) {
    if (lastDonationDate == null) {
      return true; // Never donated before, eligible
    }

    final daysSinceLastDonation = DateTime.now().difference(lastDonationDate).inDays;
    return daysSinceLastDonation >= minimumDaysBetweenDonations;
  }

  // Get next eligible date
  static DateTime? getNextEligibleDate(DateTime? lastDonationDate) {
    if (lastDonationDate == null) {
      return null; // Already eligible
    }

    if (isEligible(lastDonationDate)) {
      return null; // Already eligible
    }

    return lastDonationDate.add(Duration(days: minimumDaysBetweenDonations));
  }

  // Get days until eligible
  static int getDaysUntilEligible(DateTime? lastDonationDate) {
    if (lastDonationDate == null || isEligible(lastDonationDate)) {
      return 0;
    }

    final nextEligibleDate = getNextEligibleDate(lastDonationDate);
    if (nextEligibleDate == null) return 0;

    return nextEligibleDate.difference(DateTime.now()).inDays;
  }

  // Get eligibility message
  static String getEligibilityMessage(DateTime? lastDonationDate) {
    if (isEligible(lastDonationDate)) {
      return 'You are eligible to donate blood!';
    }

    final daysUntil = getDaysUntilEligible(lastDonationDate);
    return 'You can donate again in $daysUntil days';
  }

  // Get percentage progress towards eligibility
  static double getEligibilityProgress(DateTime? lastDonationDate) {
    if (lastDonationDate == null || isEligible(lastDonationDate)) {
      return 1.0;
    }

    final daysSinceDonation = DateTime.now().difference(lastDonationDate).inDays;
    return (daysSinceDonation / minimumDaysBetweenDonations).clamp(0.0, 1.0);
  }
}
