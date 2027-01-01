import 'package:flutter_test/flutter_test.dart';
import 'package:household_expense_tracker/core/utils/currency_formatter.dart';

void main() {
  test('formats whole INR amounts with Indian grouping', () {
    expect(CurrencyFormatter.format(0), '₹0');
    expect(CurrencyFormatter.format(250), '₹250');
    expect(CurrencyFormatter.format(1250), '₹1,250');
    expect(CurrencyFormatter.format(125000), '₹1,25,000');
  });

  test('formats fractional INR amounts with 2 decimals', () {
    expect(CurrencyFormatter.format(1250.5), '₹1,250.50');
  });
}
