import 'package:flutter_test/flutter_test.dart';
import 'package:aus_citizenship_test/core/services/app_update_service.dart';

void main() {
  test('version compare', () {
    expect(AppUpdateService.isLower('1.0.0', '1.0.1'), isTrue);
    expect(AppUpdateService.isLower('1.2', '1.2.0+5'), isFalse);
    expect(AppUpdateService.isLower('2.0.0', '1.9.9'), isFalse);
  });
}
