import '../domain/models.dart';

String formatMoney(int minor, String currency) {
  final sign = minor < 0 ? '-' : '';
  final whole = (minor.abs() / 100).round();
  final text = _withCommas(whole);
  return '$sign$currency $text';
}

String _withCommas(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    buffer.write(raw[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write(',');
  }
  return buffer.toString();
}

String shortDate(DateTime date) {
  return '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String shortTime(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

String kindLabel(TransactionKind kind) {
  return switch (kind) {
    TransactionKind.expense => 'Expense',
    TransactionKind.income => 'Income',
    TransactionKind.transfer => 'Transfer',
  };
}

String accountTypeLabel(AccountType type) {
  return switch (type) {
    AccountType.cash => 'Cash',
    AccountType.bank => 'Bank account',
    AccountType.creditCard => 'Credit card',
    AccountType.wallet => 'Mobile wallet',
    AccountType.savings => 'Savings',
  };
}
