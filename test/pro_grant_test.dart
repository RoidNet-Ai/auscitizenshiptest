import 'package:aus_citizenship_test/core/config/iap_config.dart';
import 'package:aus_citizenship_test/core/services/pro_grant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final d0 = DateTime(2027, 3, 1, 10);

  test('a 1 week pass runs 7 days from purchase, then closes', () {
    final g = ProGrant.fromPurchases([(IAPConfig.weekProductId, d0)]);
    expect(g.activeAt(d0.add(const Duration(days: 6, hours: 23))), isTrue);
    expect(g.activeAt(d0.add(const Duration(days: 7, minutes: 1))), isFalse);
  });

  test('a 1 month pass runs 30 days', () {
    final g = ProGrant.fromPurchases([(IAPConfig.monthProductId, d0)]);
    expect(g.activeAt(d0.add(const Duration(days: 29))), isTrue);
    expect(g.activeAt(d0.add(const Duration(days: 31))), isFalse);
  });

  test('a second pass bought early extends the first', () {
    final g = ProGrant.fromPurchases([
      (IAPConfig.weekProductId, d0),
      (IAPConfig.weekProductId, d0.add(const Duration(days: 3))),
    ]);
    expect(g.activeAt(d0.add(const Duration(days: 13))), isTrue);
    expect(g.activeAt(d0.add(const Duration(days: 15))), isFalse);
  });

  test('a pass bought after the last one ended ends 7 days after its own date', () {
    final g = ProGrant.fromPurchases([
      (IAPConfig.weekProductId, d0),
      (IAPConfig.weekProductId, d0.add(const Duration(days: 20))),
    ]);
    expect(g.activeAt(d0.add(const Duration(days: 26))), isTrue);
    expect(g.activeAt(d0.add(const Duration(days: 28))), isFalse);
  });

  test('lifetime never expires and unknown products are ignored', () {
    final g = ProGrant.fromPurchases([('other.product', d0), (IAPConfig.lifetimeProductId, d0)]);
    expect(g.activeAt(d0.add(const Duration(days: 9000))), isTrue);
    expect(ProGrant.fromPurchases([('other.product', d0)]).activeAt(d0), isFalse);
  });

  test('the grant survives a round trip through storage', () {
    final g = ProGrant.fromPurchases([(IAPConfig.monthProductId, d0)]);
    final back = ProGrant.decode(g.encode());
    expect(back.expiresAt, g.expiresAt);
    expect(ProGrant.decode('garbage').activeAt(d0), isFalse);
  });
}
