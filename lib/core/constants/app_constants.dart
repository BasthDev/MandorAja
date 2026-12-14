class AppConstants {
  AppConstants._();

  static const String appName = 'MandorAja';

  // Indonesia geographic bounding box (PLAN.md Section 2.A)
  static const double minLatitude = -11.5;
  static const double maxLatitude = 6.5;
  static const double minLongitude = 94.5;
  static const double maxLongitude = 141.5;

  // Business limits (PLAN.md Section 2.A & 3.D)
  static const int maxPendingSurveysPerClient = 3;
  static const int maxPaymentUploadAttempts = 5;
  static const int warrantyDays = 90;

  // Storage buckets
  static const String bucketPaymentProofs = 'payment-proofs';
  static const String bucketProjectPhotos = 'project-photos';
  static const String bucketExpenseReceipts = 'expense-receipts';

  static bool isWithinIndonesiaBounds(double lat, double lng) {
    return lat >= minLatitude &&
        lat <= maxLatitude &&
        lng >= minLongitude &&
        lng <= maxLongitude;
  }
}
