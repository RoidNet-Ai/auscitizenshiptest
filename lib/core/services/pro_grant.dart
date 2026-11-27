import 'dart:convert';

import '../config/iap_config.dart';

/// What the user has bought. Passes are non-renewing, and iOS non-renewing
/// subscriptions carry no duration the store can expire, so access is worked
/// out here from the purchase dates: a pass runs for its days from the
/// purchase (a second pass extends the first). Lifetime never expires.
class ProGrant {
  const ProGrant({this.lifetime = false, this.expiresAt});

  static const none = ProGrant();

  final bool lifetime;
  final DateTime? expiresAt;

  bool activeAt(DateTime now) => lifetime || (expiresAt != null && now.isBefore(expiresAt!));

  /// Builds the grant from the store's purchase list: (product id, purchase date).
  factory ProGrant.fromPurchases(Iterable<(String, DateTime)> purchases) {
    final sorted = purchases.toList()..sort((a, b) => a.$2.compareTo(b.$2));
    var lifetime = false;
    DateTime? end;
    for (final (id, date) in sorted) {
      if (id.startsWith(IAPConfig.lifetimeProductId)) {
        lifetime = true;
        continue;
      }
      final days = IAPConfig.passDays(id);
      if (days == null) continue;
      final from = end != null && end.isAfter(date) ? end : date;
      end = from.add(Duration(days: days));
    }
    return ProGrant(lifetime: lifetime, expiresAt: end);
  }

  String encode() => jsonEncode({'l': lifetime, 'e': expiresAt?.millisecondsSinceEpoch});

  factory ProGrant.decode(String? s) {
    if (s == null) return none;
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      final e = j['e'] as int?;
      return ProGrant(
        lifetime: j['l'] as bool? ?? false,
        expiresAt: e == null ? null : DateTime.fromMillisecondsSinceEpoch(e),
      );
    } catch (_) {
      return none;
    }
  }
}
