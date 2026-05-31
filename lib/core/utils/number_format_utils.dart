import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

class NumberFormatUtils {
  NumberFormatUtils._();

  static final NumberFormat _numberFormat = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _wholeNumberFormat = NumberFormat('#,##0', 'en_US');

  static String formatAmount(double amount) =>
      _numberFormat.format(amount);

  static String formatAmountWithSymbol(double amount, String symbol) =>
      '${_numberFormat.format(amount)} $symbol';

  static String formatDecimal(Decimal amount) =>
      _numberFormat.format(amount.toDouble());

  static String formatDecimalWithSymbol(Decimal amount, String symbol) =>
      '${_numberFormat.format(amount.toDouble())} $symbol';

  static String formatCount(int count) => _wholeNumberFormat.format(count);

  static Decimal toDecimal(double value) =>
      Decimal.parse(value.toStringAsFixed(10));

  static Decimal sumDoubles(Iterable<double> values) {
    return values.fold(
      Decimal.zero,
      (sum, v) => sum + toDecimal(v),
    );
  }
}
