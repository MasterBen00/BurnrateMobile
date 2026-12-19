import 'models.dart';

class TransactionSearch {
  const TransactionSearch({
    this.text = '',
    this.accountId,
    this.categoryId,
    this.from,
    this.to,
  });

  final String text;
  final String? accountId;
  final String? categoryId;
  final DateTime? from;
  final DateTime? to;

  bool matches(MoneyTransaction transaction) {
    final occurred = transaction.occurredAt.toUtc();
    final day = DateTime.utc(occurred.year, occurred.month, occurred.day);
    return (transaction.note ?? '').toLowerCase().contains(
          text.trim().toLowerCase(),
        ) &&
        (accountId == null ||
            accountId == transaction.accountId ||
            accountId == transaction.toAccountId) &&
        (categoryId == null || categoryId == transaction.categoryId) &&
        (from == null || !day.isBefore(_utcDay(from!))) &&
        (to == null || !day.isAfter(_utcDay(to!)));
  }

  static DateTime _utcDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  Map<String, String> queryParameters(int page) => {
    'page': '$page',
    if (text.trim().isNotEmpty) 'q': text.trim(),
    'accountId': ?accountId,
    'categoryId': ?categoryId,
    if (from case final date?)
      'from': _utcDay(date).toIso8601String().split('T').first,
    if (to case final date?)
      'to': _utcDay(date).toIso8601String().split('T').first,
  };
}

class TransactionSearchPage {
  const TransactionSearchPage({
    required this.transactions,
    required this.tags,
    required this.nextPage,
  });

  final List<MoneyTransaction> transactions;
  final Map<String, List<String>> tags;
  final int? nextPage;
}
