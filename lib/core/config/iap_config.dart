/// Subscription hooks. Product IDs match the store listings once created.
class IAPConfig {
  static const String monthlyId = 'auscitizenship.monthly';
  static const String yearlyId = 'auscitizenship.yearly';
  static const Set<String> allProductIds = {monthlyId, yearlyId};
  static const String premiumStatusKey = 'is_premium';
}
