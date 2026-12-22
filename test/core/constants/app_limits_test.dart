import 'package:fintrack/core/constants/app_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('batas nominal konsisten dengan jumlah digit yang diizinkan', () {
    expect(
      AppLimits.maxAmount.toString().length,
      AppLimits.maxAmountDigits,
      reason: 'formatter membatasi digit, validator membatasi nilai',
    );
    expect(AppLimits.maxAmount, 999999999999);
  });
}
