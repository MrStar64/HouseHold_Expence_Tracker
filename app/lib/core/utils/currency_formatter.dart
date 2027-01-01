import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _wholeInr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _decimalInr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// Formats an amount in Indian Rupees (e.g., ₹1,250 or ₹1,250.50).
  static String format(double amount) {
    final hasDecimals = (amount - amount.truncateToDouble()).abs() >= 0.005;
    return hasDecimals ? _decimalInr.format(amount) : _wholeInr.format(amount);
  }
}
