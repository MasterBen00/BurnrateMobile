import '../domain/models.dart';

class BootstrapPayload {
  const BootstrapPayload({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.serverTime,
    this.budgets = const [],
    this.recurringRules = const [],
    this.goals = const [],
    this.subscriptions = const [],
    this.tags = const [],
    this.transactionTags = const {},
  });

  final List<Account> accounts;
  final List<Category> categories;
  final List<MoneyTransaction> transactions;
  final String serverTime;
  final List<Budget> budgets;
  final List<RecurringRule> recurringRules;
  final List<Goal> goals;
  final List<SubscriptionItem> subscriptions;
  final List<Tag> tags;
  final Map<String, List<String>> transactionTags;

  factory BootstrapPayload.fromJson(Map<String, dynamic> json) {
    return BootstrapPayload(
      accounts: (json['accounts'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(Account.fromJson)
          .toList(),
      categories: (json['categories'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(Category.fromJson)
          .toList(),
      transactions: (json['transactions'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(MoneyTransaction.fromJson)
          .toList(),
      budgets: (json['budgets'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(Budget.fromJson)
          .toList(),
      recurringRules: (json['recurringRules'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(RecurringRule.fromJson)
          .toList(),
      goals: (json['goals'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(Goal.fromJson)
          .toList(),
      subscriptions: (json['subscriptions'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(SubscriptionItem.fromJson)
          .toList(),
      tags: (json['tags'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(Tag.fromJson)
          .toList(),
      transactionTags: (json['transactionTags'] as Map<String, dynamic>? ?? {})
          .map(
            (key, value) =>
                MapEntry(key, (value as List<dynamic>? ?? []).cast<String>()),
          ),
      serverTime:
          json['serverTime'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accounts': accounts.map((account) => account.toCacheJson()).toList(),
      'categories': categories
          .map((category) => category.toCacheJson())
          .toList(),
      'transactions': transactions.map((tx) => tx.toCacheJson()).toList(),
      'budgets': budgets.map((budget) => budget.toCacheJson()).toList(),
      'recurringRules': recurringRules
          .map((rule) => rule.toCacheJson())
          .toList(),
      'goals': goals.map((goal) => goal.toCacheJson()).toList(),
      'subscriptions': subscriptions.map((sub) => sub.toCacheJson()).toList(),
      'tags': tags.map((tag) => tag.toCacheJson()).toList(),
      'transactionTags': transactionTags,
      'serverTime': serverTime,
    };
  }
}
