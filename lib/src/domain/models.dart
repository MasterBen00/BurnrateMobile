import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum TransactionKind { expense, income, transfer }

enum CategoryNature { mandatory, discretionary, income, transfer }

enum AccountType { cash, bank, creditCard, wallet, savings }

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.openingBalanceMinor,
    required this.includeInBurn,
    required this.includeInRunway,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currency;
  final int openingBalanceMinor;
  final bool includeInBurn;
  final bool includeInRunway;

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] as String,
      name: json['name'] as String,
      type: accountTypeFromApi(json['type'] as String? ?? 'cash'),
      currency: json['currency'] as String? ?? 'BDT',
      openingBalanceMinor: json['openingBalance'] as int? ?? 0,
      includeInBurn: json['includeInBurn'] as bool? ?? true,
      includeInRunway: json['includeInRunway'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'name': name,
      'type': accountTypeToApi(type),
      'currency': currency,
      'openingBalance': openingBalanceMinor,
      'includeInBurn': includeInBurn,
      'includeInRunway': includeInRunway,
    };
  }

  Account copyWith({
    String? name,
    AccountType? type,
    int? openingBalanceMinor,
    bool? includeInBurn,
    bool? includeInRunway,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      includeInBurn: includeInBurn ?? this.includeInBurn,
      includeInRunway: includeInRunway ?? this.includeInRunway,
    );
  }
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.nature,
    required this.color,
    this.parentId,
    this.icon = Icons.circle_outlined,
  });

  final String id;
  final String name;
  final CategoryNature nature;
  final Color color;
  final String? parentId;
  final IconData icon;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      name: json['name'] as String,
      parentId: json['parentId'] as String?,
      nature: categoryNatureFromApi(
        json['nature'] as String? ?? 'discretionary',
      ),
      color: colorFromHex(json['color'] as String?),
      icon: iconFromApi(json['icon'] as String?),
    );
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'name': name,
      'parentId': parentId,
      'nature': categoryNatureToApi(nature),
      'color': colorToHex(color),
      'icon': 'circle',
    };
  }

  Category copyWith({
    String? name,
    CategoryNature? nature,
    Color? color,
    IconData? icon,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      parentId: parentId,
      nature: nature ?? this.nature,
      color: color ?? this.color,
      icon: icon ?? this.icon,
    );
  }
}

class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.kind,
    required this.amountMinor,
    required this.currency,
    required this.accountId,
    required this.categoryId,
    required this.occurredAt,
    this.toAccountId,
    this.note,
    this.isRecurring = false,
    this.updatedAt,
  });

  final String id;
  final TransactionKind kind;
  final int amountMinor;
  final String currency;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final DateTime occurredAt;
  final String? note;
  final bool isRecurring;
  final String? updatedAt;

  factory MoneyTransaction.fromJson(Map<String, dynamic> json) {
    return MoneyTransaction(
      id: json['id'] as String,
      kind: transactionKindFromApi(json['kind'] as String? ?? 'expense'),
      amountMinor: json['amount'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'BDT',
      accountId: json['accountId'] as String,
      toAccountId: json['toAccountId'] as String?,
      categoryId: json['categoryId'] as String?,
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      note: json['note'] as String?,
      isRecurring:
          (json['sourceRuleId'] as String?) != null ||
          json['kind'] == 'recurring_instance',
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'kind': kind == TransactionKind.expense && isRecurring
          ? 'recurring_instance'
          : transactionKindToApi(kind),
      'amount': amountMinor,
      'currency': currency,
      'accountId': accountId,
      'toAccountId': toAccountId,
      'categoryId': categoryId,
      'note': note,
      'occurredAt': occurredAt.toUtc().toIso8601String(),
      'timezone': DateTime.now().timeZoneName,
      'sourceRuleId': null,
    };
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'kind': transactionKindToApi(kind),
      'amount': amountMinor,
      'currency': currency,
      'accountId': accountId,
      'toAccountId': toAccountId,
      'categoryId': categoryId,
      'occurredAt': occurredAt.toUtc().toIso8601String(),
      'note': note,
      'sourceRuleId': isRecurring ? 'local-recurring' : null,
      'updatedAt': updatedAt,
    };
  }

  MoneyTransaction copyWith({
    TransactionKind? kind,
    int? amountMinor,
    String? accountId,
    String? toAccountId,
    String? categoryId,
    DateTime? occurredAt,
    String? note,
    String? updatedAt,
  }) {
    return MoneyTransaction(
      id: id,
      kind: kind ?? this.kind,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      isRecurring: isRecurring,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class CategorySpend {
  const CategorySpend(this.category, this.amountMinor, this.percent);

  final Category category;
  final int amountMinor;
  final double percent;
}

class CashflowPoint {
  const CashflowPoint(this.date, this.netMinor);

  final DateTime date;
  final int netMinor;
}

class MobileUserProfile {
  const MobileUserProfile({
    required this.id,
    required this.email,
    required this.role,
  });

  final String id;
  final String email;
  final String role;

  factory MobileUserProfile.fromJson(Map<String, dynamic> json) {
    return MobileUserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'role': role};
}

class MobileSessionResult {
  const MobileSessionResult({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  final String token;
  final DateTime expiresAt;
  final MobileUserProfile user;
}

class OutboxOperation {
  const OutboxOperation({
    required this.id,
    required this.method,
    required this.path,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    this.label,
    this.conflict = false,
  });

  final String id;
  final String method;
  final String path;
  final String entityType;
  final String entityId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final String? label;
  final bool conflict;

  factory OutboxOperation.fromJson(Map<String, dynamic> json) {
    return OutboxOperation(
      id: json['id'] as String,
      method: json['method'] as String,
      path: json['path'] as String,
      entityType: json['entityType'] as String,
      entityId: json['entityId'] as String,
      payload: (json['payload'] as Map<String, dynamic>? ?? {}),
      createdAt: DateTime.parse(json['createdAt'] as String),
      label: json['label'] as String?,
      conflict: json['conflict'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'method': method,
    'path': path,
    'entityType': entityType,
    'entityId': entityId,
    'payload': payload,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'label': label,
    'conflict': conflict,
  };

  OutboxOperation copyWith({bool? conflict, String? path, String? method}) {
    return OutboxOperation(
      id: id,
      method: method ?? this.method,
      path: path ?? this.path,
      entityType: entityType,
      entityId: entityId,
      payload: payload,
      createdAt: createdAt,
      label: label,
      conflict: conflict ?? this.conflict,
    );
  }
}

class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.amountMinor,
    required this.currency,
  });

  final String id;
  final String categoryId;
  final int amountMinor;
  final String currency;

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'] as String? ?? 'budget-${json['categoryId']}',
      categoryId: json['categoryId'] as String,
      amountMinor: json['amount'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'BDT',
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'categoryId': categoryId,
    'amount': amountMinor,
    'currency': currency,
  };
}

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.label,
    required this.amountMinor,
    required this.accountId,
    required this.categoryId,
    required this.cadence,
    required this.kind,
    this.paused = false,
  });

  final String id;
  final String label;
  final int amountMinor;
  final String accountId;
  final String categoryId;
  final String cadence;
  final TransactionKind kind;
  final bool paused;

  factory RecurringRule.fromJson(Map<String, dynamic> json) {
    return RecurringRule(
      id: json['id'] as String,
      label: json['label'] as String? ?? 'Recurring',
      amountMinor: json['amount'] as int? ?? 0,
      accountId: json['accountId'] as String,
      categoryId: json['categoryId'] as String? ?? '',
      cadence: json['cadence'] as String? ?? 'monthly',
      kind: transactionKindFromApi(json['kind'] as String? ?? 'expense'),
      paused: json['pausedAt'] != null || json['paused'] == true,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'label': label,
    'amount': amountMinor,
    'accountId': accountId,
    'categoryId': categoryId,
    'cadence': cadence,
    'kind': transactionKindToApi(kind),
    'paused': paused,
  };
}

class Goal {
  const Goal({
    required this.id,
    required this.label,
    required this.targetMinor,
    required this.savedMinor,
    required this.currency,
    required this.targetDate,
  });

  final String id;
  final String label;
  final int targetMinor;
  final int savedMinor;
  final String currency;
  final DateTime targetDate;

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as String,
      label: json['label'] as String? ?? 'Goal',
      targetMinor: json['targetAmount'] as int? ?? 0,
      savedMinor:
          json['savedAmount'] as int? ?? json['savedMinor'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'BDT',
      targetDate: DateTime.parse(
        json['targetDate'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'label': label,
    'targetAmount': targetMinor,
    'savedAmount': savedMinor,
    'currency': currency,
    'targetDate': targetDate.toUtc().toIso8601String(),
  };
}

class SubscriptionItem {
  const SubscriptionItem({
    required this.id,
    required this.service,
    required this.amountMinor,
    required this.cadence,
    required this.nextRenewalAt,
    required this.accountId,
    required this.categoryId,
    this.canceled = false,
  });

  final String id;
  final String service;
  final int amountMinor;
  final String cadence;
  final DateTime nextRenewalAt;
  final String accountId;
  final String categoryId;
  final bool canceled;

  factory SubscriptionItem.fromJson(Map<String, dynamic> json) {
    return SubscriptionItem(
      id: json['id'] as String,
      service: json['service'] as String? ?? 'Subscription',
      amountMinor: json['amount'] as int? ?? 0,
      cadence: json['cadence'] as String? ?? 'monthly',
      nextRenewalAt: DateTime.parse(
        json['nextRenewalAt'] as String? ?? DateTime.now().toIso8601String(),
      ),
      accountId: json['accountId'] as String,
      categoryId: json['categoryId'] as String? ?? '',
      canceled: json['canceledAt'] != null || json['canceled'] == true,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'service': service,
    'amount': amountMinor,
    'cadence': cadence,
    'nextRenewalAt': nextRenewalAt.toUtc().toIso8601String(),
    'accountId': accountId,
    'categoryId': categoryId,
    'canceled': canceled,
  };
}

class Tag {
  const Tag({required this.id, required this.name, required this.color});

  final String id;
  final String name;
  final Color color;

  factory Tag.fromJson(Map<String, dynamic> json) {
    return Tag(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Tag',
      color: colorFromHex(json['color'] as String?),
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'name': name,
    'color': colorToHex(color),
  };
}

TransactionKind transactionKindFromApi(String value) {
  return switch (value) {
    'income' => TransactionKind.income,
    'transfer' => TransactionKind.transfer,
    _ => TransactionKind.expense,
  };
}

String transactionKindToApi(TransactionKind kind) {
  return switch (kind) {
    TransactionKind.expense => 'expense',
    TransactionKind.income => 'income',
    TransactionKind.transfer => 'transfer',
  };
}

CategoryNature categoryNatureFromApi(String value) {
  return switch (value) {
    'mandatory' => CategoryNature.mandatory,
    'income' => CategoryNature.income,
    'transfer' => CategoryNature.transfer,
    _ => CategoryNature.discretionary,
  };
}

String categoryNatureToApi(CategoryNature nature) {
  return switch (nature) {
    CategoryNature.mandatory => 'mandatory',
    CategoryNature.discretionary => 'discretionary',
    CategoryNature.income => 'income',
    CategoryNature.transfer => 'transfer',
  };
}

AccountType accountTypeFromApi(String value) {
  return switch (value) {
    'bank' => AccountType.bank,
    'card' => AccountType.creditCard,
    'creditCard' => AccountType.creditCard,
    'savings' => AccountType.savings,
    'bkash' => AccountType.wallet,
    'nagad' => AccountType.wallet,
    'digital_wallet' => AccountType.wallet,
    'wallet' => AccountType.wallet,
    _ => AccountType.cash,
  };
}

String accountTypeToApi(AccountType type) {
  return switch (type) {
    AccountType.cash => 'cash',
    AccountType.bank => 'bank',
    AccountType.creditCard => 'card',
    AccountType.wallet => 'digital_wallet',
    AccountType.savings => 'savings',
  };
}

Color colorFromHex(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) {
    return emerald;
  }
  return Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);
}

String colorToHex(Color color) {
  final value = color.toARGB32() & 0xFFFFFF;
  return '#${value.toRadixString(16).padLeft(6, '0')}';
}

IconData iconFromApi(String? icon) {
  return switch (icon) {
    'home' => Icons.home_outlined,
    'utensils' => Icons.restaurant_outlined,
    'car' => Icons.directions_car_outlined,
    'bus' => Icons.directions_bus_outlined,
    'wallet' => Icons.account_balance_wallet_outlined,
    'credit-card' => Icons.credit_card,
    'trending-up' => Icons.trending_up,
    'repeat' => Icons.autorenew_outlined,
    _ => Icons.circle_outlined,
  };
}
