import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bootstrap_payload.dart';
import '../data/local_offline_store.dart';
import '../data/mobile_api_client.dart';
import '../domain/models.dart';
import '../domain/transaction_search.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class BurnrateStore extends ChangeNotifier {
  BurnrateStore({
    required this._accounts,
    required this._categories,
    required this._transactions,
    List<Budget>? budgets,
    List<RecurringRule>? recurringRules,
    List<Goal>? goals,
    List<SubscriptionItem>? subscriptions,
    List<Tag>? tags,
    Map<String, List<String>>? transactionTags,
    this.themeMode = ThemeMode.system,
  }) : budgets = budgets ?? <Budget>[],
       recurringRules = recurringRules ?? <RecurringRule>[],
       goals = goals ?? <Goal>[],
       subscriptions = subscriptions ?? <SubscriptionItem>[],
       tags = tags ?? <Tag>[],
       transactionTags = transactionTags ?? <String, List<String>>{};

  factory BurnrateStore.seeded() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return BurnrateStore(
      accounts: const [
        Account(
          id: 'cash',
          name: 'Cash',
          type: AccountType.cash,
          currency: 'BDT',
          openingBalanceMinor: 1820000,
          includeInBurn: true,
          includeInRunway: true,
        ),
        Account(
          id: 'bkash',
          name: 'bKash',
          type: AccountType.wallet,
          currency: 'BDT',
          openingBalanceMinor: 740000,
          includeInBurn: true,
          includeInRunway: true,
        ),
        Account(
          id: 'bank',
          name: 'City Bank',
          type: AccountType.bank,
          currency: 'BDT',
          openingBalanceMinor: 4260000,
          includeInBurn: true,
          includeInRunway: true,
        ),
      ],
      categories: const [
        Category(
          id: 'food',
          name: 'Food',
          nature: CategoryNature.mandatory,
          color: emerald,
          icon: Icons.restaurant_outlined,
        ),
        Category(
          id: 'rent',
          name: 'Rent',
          nature: CategoryNature.mandatory,
          color: blue,
          icon: Icons.home_outlined,
        ),
        Category(
          id: 'transport',
          name: 'Transport',
          nature: CategoryNature.discretionary,
          color: amber,
          icon: Icons.directions_bus_outlined,
        ),
        Category(
          id: 'subscriptions',
          name: 'Subscriptions',
          nature: CategoryNature.discretionary,
          color: violet,
          icon: Icons.autorenew_outlined,
        ),
        Category(
          id: 'income',
          name: 'Salary',
          nature: CategoryNature.income,
          color: emerald,
          icon: Icons.trending_up,
        ),
      ],
      transactions: [
        MoneyTransaction(
          id: 't1',
          kind: TransactionKind.income,
          amountMinor: 16500000,
          currency: 'BDT',
          accountId: 'bank',
          categoryId: 'income',
          occurredAt: today.subtract(const Duration(days: 19)),
          note: 'June salary',
          isRecurring: true,
        ),
        MoneyTransaction(
          id: 't2',
          kind: TransactionKind.expense,
          amountMinor: 4200000,
          currency: 'BDT',
          accountId: 'bank',
          categoryId: 'rent',
          occurredAt: today.subtract(const Duration(days: 18)),
          note: 'Apartment rent',
          isRecurring: true,
        ),
        MoneyTransaction(
          id: 't3',
          kind: TransactionKind.expense,
          amountMinor: 68000,
          currency: 'BDT',
          accountId: 'bkash',
          categoryId: 'food',
          occurredAt: today.subtract(const Duration(days: 1)),
          note: 'Lunch',
        ),
        MoneyTransaction(
          id: 't4',
          kind: TransactionKind.expense,
          amountMinor: 125000,
          currency: 'BDT',
          accountId: 'cash',
          categoryId: 'transport',
          occurredAt: today.subtract(const Duration(days: 2)),
          note: 'CNG and rideshare',
        ),
        MoneyTransaction(
          id: 't5',
          kind: TransactionKind.expense,
          amountMinor: 149900,
          currency: 'BDT',
          accountId: 'bank',
          categoryId: 'subscriptions',
          occurredAt: today.subtract(const Duration(days: 3)),
          note: 'Design tools',
          isRecurring: true,
        ),
        MoneyTransaction(
          id: 't6',
          kind: TransactionKind.expense,
          amountMinor: 92000,
          currency: 'BDT',
          accountId: 'bkash',
          categoryId: 'food',
          occurredAt: today.subtract(const Duration(days: 5)),
          note: 'Groceries',
        ),
        MoneyTransaction(
          id: 't7',
          kind: TransactionKind.transfer,
          amountMinor: 200000,
          currency: 'BDT',
          accountId: 'bank',
          toAccountId: 'bkash',
          categoryId: null,
          occurredAt: today.subtract(const Duration(days: 6)),
          note: 'Wallet top-up',
        ),
      ],
      budgets: const [
        Budget(
          id: 'budget-food',
          categoryId: 'food',
          amountMinor: 900000,
          currency: 'BDT',
        ),
        Budget(
          id: 'budget-transport',
          categoryId: 'transport',
          amountMinor: 500000,
          currency: 'BDT',
        ),
      ],
      recurringRules: const [
        RecurringRule(
          id: 'rule-rent',
          label: 'Apartment rent',
          amountMinor: 4200000,
          accountId: 'bank',
          categoryId: 'rent',
          cadence: 'monthly',
          kind: TransactionKind.expense,
        ),
        RecurringRule(
          id: 'rule-salary',
          label: 'Salary',
          amountMinor: 16500000,
          accountId: 'bank',
          categoryId: 'income',
          cadence: 'monthly',
          kind: TransactionKind.income,
        ),
      ],
      goals: [
        Goal(
          id: 'goal-emergency',
          label: 'Emergency fund',
          targetMinor: 50000000,
          savedMinor: 13750000,
          currency: 'BDT',
          targetDate: today.add(const Duration(days: 180)),
        ),
      ],
      subscriptions: [
        SubscriptionItem(
          id: 'sub-design',
          service: 'Design tools',
          amountMinor: 149900,
          cadence: 'monthly',
          nextRenewalAt: today.add(const Duration(days: 27)),
          accountId: 'bank',
          categoryId: 'subscriptions',
        ),
      ],
      tags: const [
        Tag(id: 'tag-urgent', name: 'Urgent', color: rose),
        Tag(id: 'tag-review', name: 'Review', color: blue),
      ],
    );
  }

  static const _baseUrlKey = 'burnrate.mobile.baseUrl';
  static const _bearerTokenKey = 'burnrate.mobile.bearerToken';
  static const _cookieHeaderKey = 'burnrate.mobile.cookieHeader';
  static const _lastSyncKey = 'burnrate.mobile.lastSyncAt';
  static const _sessionExpiresAtKey = 'burnrate.mobile.sessionExpiresAt';
  static const _userProfileKey = 'burnrate.mobile.userProfile';
  static const _nextRetryAtKey = 'burnrate.mobile.nextRetryAt';
  static const _retryAttemptKey = 'burnrate.mobile.retryAttempt';
  static const _cacheKey = 'burnrate.mobile.bootstrapCache';
  static const _outboxKey = 'burnrate.mobile.outbox';

  final LocalOfflineStore _localStore = LocalOfflineStore();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  List<Account> _accounts;
  List<Category> _categories;
  final List<MoneyTransaction> _transactions;
  final List<Budget> budgets;
  final List<RecurringRule> recurringRules;
  final List<Goal> goals;
  final List<SubscriptionItem> subscriptions;
  final List<Tag> tags;
  final Map<String, List<String>> transactionTags;
  ThemeMode themeMode;
  String baseUrl = '';
  String bearerToken = '';
  String cookieHeader = '';
  String? lastSyncAt;
  DateTime? sessionExpiresAt;
  MobileUserProfile? currentUser;
  String? syncError;
  String? authError;
  bool isSyncing = false;
  bool hasServerData = false;
  bool hasInitialized = false;
  int outboxCount = 0;
  int retryAttempt = 0;
  DateTime? nextRetryAt;
  final Set<String> conflictTransactionIds = {};
  List<OutboxOperation> pendingOutbox = const [];

  List<Account> get accounts => List.unmodifiable(_accounts);
  List<Category> get categories => List.unmodifiable(_categories);
  bool get canSync =>
      baseUrl.trim().isNotEmpty &&
      (bearerToken.trim().isNotEmpty || cookieHeader.trim().isNotEmpty);
  bool get isSessionExpired =>
      sessionExpiresAt != null && DateTime.now().isAfter(sessionExpiresAt!);

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_baseUrlKey) ?? '';
    bearerToken =
        await _secureStorage.read(key: _bearerTokenKey) ??
        prefs.getString(_bearerTokenKey) ??
        '';
    cookieHeader =
        await _secureStorage.read(key: _cookieHeaderKey) ??
        prefs.getString(_cookieHeaderKey) ??
        '';
    lastSyncAt = prefs.getString(_lastSyncKey);
    final expiresRaw = prefs.getString(_sessionExpiresAtKey);
    sessionExpiresAt = expiresRaw == null
        ? null
        : DateTime.tryParse(expiresRaw);
    final profileRaw = prefs.getString(_userProfileKey);
    if (profileRaw != null) {
      currentUser = MobileUserProfile.fromJson(
        jsonDecode(profileRaw) as Map<String, dynamic>,
      );
    }
    final retryRaw = prefs.getString(_nextRetryAtKey);
    nextRetryAt = retryRaw == null ? null : DateTime.tryParse(retryRaw);
    retryAttempt = prefs.getInt(_retryAttemptKey) ?? 0;
    await _migrateLegacyCacheIfNeeded(prefs);
    await _loadCachedBootstrap(prefs);
    await _refreshOutboxState();
    hasInitialized = true;
    notifyListeners();
    if (isSessionExpired) {
      await expireSession(keepLocalData: true);
      return;
    }
    if (canSync) await syncFromServer();
  }

  Future<void> requestLoginCode({
    required String serverUrl,
    required String email,
  }) async {
    await MobileApiClient(
      baseUrl: serverUrl.trim().isEmpty ? defaultBackendUrl : serverUrl.trim(),
      bearerToken: '',
    ).requestLoginCode(email);
  }

  Future<void> verifyLoginCode({
    required String serverUrl,
    required String email,
    required String code,
  }) async {
    final normalizedUrl = serverUrl.trim().isEmpty
        ? defaultBackendUrl
        : serverUrl.trim();
    final session = await MobileApiClient(
      baseUrl: normalizedUrl,
      bearerToken: '',
    ).verifyLoginCode(email: email, code: code);
    await saveBackendSettings(
      serverUrl: normalizedUrl,
      token: session.token,
      expiresAt: session.expiresAt,
      user: session.user,
    );
  }

  Future<void> signOut({bool keepAuthError = false}) async {
    final prefs = await SharedPreferences.getInstance();
    bearerToken = '';
    cookieHeader = '';
    currentUser = null;
    sessionExpiresAt = null;
    hasServerData = false;
    syncError = null;
    if (!keepAuthError) authError = null;
    outboxCount = 0;
    nextRetryAt = null;
    retryAttempt = 0;
    conflictTransactionIds.clear();
    pendingOutbox = const [];
    await prefs.remove(_bearerTokenKey);
    await prefs.remove(_cookieHeaderKey);
    await _secureStorage.delete(key: _bearerTokenKey);
    await _secureStorage.delete(key: _cookieHeaderKey);
    await prefs.remove(_sessionExpiresAtKey);
    await prefs.remove(_userProfileKey);
    await prefs.remove(_nextRetryAtKey);
    await prefs.remove(_retryAttemptKey);
    await prefs.remove(_cacheKey);
    await prefs.remove(_outboxKey);
    await _localStore.clearAll();
    notifyListeners();
  }

  Future<void> expireSession({bool keepLocalData = true}) async {
    final prefs = await SharedPreferences.getInstance();
    bearerToken = '';
    cookieHeader = '';
    sessionExpiresAt = null;
    authError = 'Your session expired. Sign in again to continue syncing.';
    await prefs.remove(_bearerTokenKey);
    await prefs.remove(_cookieHeaderKey);
    await prefs.remove(_sessionExpiresAtKey);
    await _secureStorage.delete(key: _bearerTokenKey);
    await _secureStorage.delete(key: _cookieHeaderKey);
    if (!keepLocalData) {
      await _localStore.clearAll();
    }
    await _refreshOutboxState();
    notifyListeners();
  }

  Future<void> saveBackendSettings({
    required String serverUrl,
    required String token,
    DateTime? expiresAt,
    MobileUserProfile? user,
    String cookie = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = serverUrl.trim();
    bearerToken = token.trim();
    cookieHeader = cookie.trim();
    sessionExpiresAt = expiresAt;
    currentUser = user;
    authError = null;
    syncError = null;
    await prefs.setString(_baseUrlKey, baseUrl);
    await _secureStorage.write(key: _bearerTokenKey, value: bearerToken);
    await _secureStorage.write(key: _cookieHeaderKey, value: cookieHeader);
    await prefs.remove(_bearerTokenKey);
    await prefs.remove(_cookieHeaderKey);
    if (expiresAt != null) {
      await prefs.setString(_sessionExpiresAtKey, expiresAt.toIso8601String());
    }
    if (user != null) {
      await prefs.setString(_userProfileKey, jsonEncode(user.toJson()));
    }
    notifyListeners();
    await syncFromServer();
  }

  Future<void> syncFromServer({bool force = false}) async {
    if (!canSync) return;
    if (isSessionExpired) {
      await expireSession(keepLocalData: true);
      return;
    }
    if (!force &&
        nextRetryAt != null &&
        DateTime.now().isBefore(nextRetryAt!)) {
      return;
    }
    isSyncing = true;
    syncError = null;
    notifyListeners();

    try {
      await flushOutbox(force: force);
      final payload = await MobileApiClient(
        baseUrl: baseUrl,
        bearerToken: bearerToken,
        cookieHeader: cookieHeader,
      ).bootstrap();
      final pending = await _localStore.readOutbox();
      _detectConflicts(payload.transactions, pending);
      _accounts = payload.accounts;
      _categories = payload.categories;
      _transactions
        ..clear()
        ..addAll(payload.transactions);
      budgets
        ..clear()
        ..addAll(payload.budgets);
      recurringRules
        ..clear()
        ..addAll(payload.recurringRules);
      goals
        ..clear()
        ..addAll(payload.goals);
      subscriptions
        ..clear()
        ..addAll(payload.subscriptions);
      tags
        ..clear()
        ..addAll(payload.tags);
      transactionTags
        ..clear()
        ..addAll(payload.transactionTags);
      for (final operation in pending) {
        if (operation.entityType == 'transaction' &&
            operation.method != 'DELETE') {
          final pendingTransaction = MoneyTransaction.fromJson(
            operation.payload,
          );
          if (_transactions.every((tx) => tx.id != pendingTransaction.id)) {
            _transactions.add(pendingTransaction);
          }
        }
      }
      hasServerData = true;
      lastSyncAt = payload.serverTime;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSyncKey, payload.serverTime);
      await _localStore.saveBootstrap(payload);
      await _clearRetry(prefs);
    } catch (error) {
      if (error is ApiException && error.statusCode == 401) {
        await expireSession(keepLocalData: true);
        return;
      }
      syncError = error.toString();
      await _scheduleRetry();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _loadCachedBootstrap(SharedPreferences prefs) async {
    final sqlitePayload = await _localStore.loadBootstrap();
    if (sqlitePayload != null) {
      _applyBootstrap(sqlitePayload);
      return;
    }
    final raw = prefs.getString(_cacheKey);
    if (raw == null) return;
    try {
      _applyBootstrap(
        BootstrapPayload.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      );
    } catch (_) {
      // Ignore corrupt cache and keep seeded fallback data.
    }
  }

  void _applyBootstrap(BootstrapPayload payload) {
    _accounts = payload.accounts;
    _categories = payload.categories;
    _transactions
      ..clear()
      ..addAll(payload.transactions);
    budgets
      ..clear()
      ..addAll(payload.budgets);
    recurringRules
      ..clear()
      ..addAll(payload.recurringRules);
    goals
      ..clear()
      ..addAll(payload.goals);
    subscriptions
      ..clear()
      ..addAll(payload.subscriptions);
    tags
      ..clear()
      ..addAll(payload.tags);
    transactionTags
      ..clear()
      ..addAll(payload.transactionTags);
    hasServerData = true;
  }

  Future<void> _migrateLegacyCacheIfNeeded(SharedPreferences prefs) async {
    final legacyCache = prefs.getString(_cacheKey);
    if (legacyCache != null && await _localStore.loadBootstrap() == null) {
      try {
        await _localStore.saveBootstrap(
          BootstrapPayload.fromJson(
            jsonDecode(legacyCache) as Map<String, dynamic>,
          ),
        );
      } catch (_) {
        // Old cache can be discarded; fresh sync will rebuild it.
      }
      await prefs.remove(_cacheKey);
    }
    final legacyOutbox = _readLegacyOutbox(
      prefs,
    ).map(_createTransactionOperation).toList();
    if (legacyOutbox.isNotEmpty && (await _localStore.readOutbox()).isEmpty) {
      await _localStore.replaceOutbox(legacyOutbox);
      await prefs.remove(_outboxKey);
    }
  }

  Future<void> flushOutbox({bool force = false}) async {
    if (!canSync) return;
    if (!force &&
        nextRetryAt != null &&
        DateTime.now().isBefore(nextRetryAt!)) {
      return;
    }
    final rows = await _localStore.readOutbox();
    pendingOutbox = rows;
    outboxCount = rows.length;
    if (rows.isEmpty) return;

    final client = MobileApiClient(
      baseUrl: baseUrl,
      bearerToken: bearerToken,
      cookieHeader: cookieHeader,
    );
    final remaining = <OutboxOperation>[];
    for (final operation in rows) {
      if (operation.conflict && !force) {
        remaining.add(operation);
        continue;
      }
      try {
        await client.replayOutboxOperation(operation);
      } catch (_) {
        remaining.add(operation);
      }
    }
    await _localStore.replaceOutbox(remaining);
    pendingOutbox = remaining;
    outboxCount = pendingOutbox.length;
    final prefs = await SharedPreferences.getInstance();
    if (remaining.isEmpty) {
      await _clearRetry(prefs);
    } else {
      await _scheduleRetry();
    }
  }

  Future<void> _enqueueOutbox(OutboxOperation operation) async {
    await _localStore.enqueueOutbox(operation);
    await _refreshOutboxState();
    await _scheduleRetry();
  }

  Future<void> _refreshOutboxState() async {
    pendingOutbox = await _localStore.readOutbox();
    outboxCount = pendingOutbox.length;
    conflictTransactionIds
      ..clear()
      ..addAll(
        pendingOutbox
            .where((operation) => operation.conflict)
            .map((operation) => operation.entityId),
      );
  }

  List<MoneyTransaction> _readLegacyOutbox(SharedPreferences prefs) {
    final raw = prefs.getString(_outboxKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MoneyTransaction.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _scheduleRetry() async {
    final prefs = await SharedPreferences.getInstance();
    retryAttempt = math.min(retryAttempt + 1, 6);
    final seconds = math.min(30 * math.pow(2, retryAttempt - 1).round(), 1800);
    nextRetryAt = DateTime.now().add(Duration(seconds: seconds));
    await prefs.setInt(_retryAttemptKey, retryAttempt);
    await prefs.setString(_nextRetryAtKey, nextRetryAt!.toIso8601String());
  }

  Future<void> _clearRetry(SharedPreferences prefs) async {
    retryAttempt = 0;
    nextRetryAt = null;
    await prefs.remove(_retryAttemptKey);
    await prefs.remove(_nextRetryAtKey);
  }

  void _detectConflicts(
    List<MoneyTransaction> serverTransactions,
    List<OutboxOperation> pendingOperations,
  ) {
    final marked = <OutboxOperation>[];
    for (final operation in pendingOperations) {
      if (operation.entityType != 'transaction') {
        marked.add(operation);
        continue;
      }
      final pending = operation.method == 'DELETE'
          ? null
          : MoneyTransaction.fromJson(operation.payload);
      var conflict = operation.conflict;
      final sameId = serverTransactions.where(
        (tx) => tx.id == operation.entityId,
      );
      final baseUpdatedAt = operation.payload['_baseUpdatedAt'] as String?;
      if (baseUpdatedAt != null &&
          sameId.isNotEmpty &&
          sameId.first.updatedAt != null &&
          sameId.first.updatedAt != baseUpdatedAt) {
        conflict = true;
      }
      if (!conflict && pending != null) {
        final possibleDuplicate = serverTransactions.any((server) {
          final sameDay =
              server.occurredAt.year == pending.occurredAt.year &&
              server.occurredAt.month == pending.occurredAt.month &&
              server.occurredAt.day == pending.occurredAt.day;
          return server.id != pending.id &&
              server.kind == pending.kind &&
              server.amountMinor == pending.amountMinor &&
              server.accountId == pending.accountId &&
              server.categoryId == pending.categoryId &&
              server.note == pending.note &&
              sameDay;
        });
        if (possibleDuplicate) conflict = true;
      }
      marked.add(operation.copyWith(conflict: conflict));
    }
    unawaited(
      _localStore.replaceOutbox(marked).then((_) => _refreshOutboxState()),
    );
  }

  Future<void> keepMobileConflict(String operationId) async {
    final rows = await _localStore.readOutbox();
    await _localStore.replaceOutbox(
      rows
          .map(
            (operation) => operation.id == operationId
                ? operation.copyWith(conflict: false)
                : operation,
          )
          .toList(),
    );
    await _refreshOutboxState();
    await syncFromServer(force: true);
  }

  Future<void> keepServerConflict(String operationId) async {
    await _removeOutboxOperation(operationId);
    await syncFromServer(force: true);
  }

  Future<void> discardQueuedChange(String operationId) async {
    await _removeOutboxOperation(operationId);
    notifyListeners();
  }

  Future<void> duplicateConflictAsNew(String operationId) async {
    final rows = await _localStore.readOutbox();
    OutboxOperation? operation;
    for (final row in rows) {
      if (row.id == operationId) {
        operation = row;
        break;
      }
    }
    if (operation == null || operation.entityType != 'transaction') return;
    final original = MoneyTransaction.fromJson(operation.payload);
    final duplicate = MoneyTransaction(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      kind: original.kind,
      amountMinor: original.amountMinor,
      currency: original.currency,
      accountId: original.accountId,
      toAccountId: original.toAccountId,
      categoryId: original.categoryId,
      occurredAt: original.occurredAt,
      note: original.note,
      isRecurring: original.isRecurring,
    );
    _transactions.add(duplicate);
    final next = rows.where((row) => row.id != operationId).followedBy([
      _createTransactionOperation(duplicate),
    ]).toList();
    await _localStore.replaceOutbox(next);
    await _refreshOutboxState();
    notifyListeners();
  }

  Future<void> _removeOutboxOperation(String operationId) async {
    final rows = await _localStore.readOutbox();
    await _localStore.replaceOutbox(
      rows.where((operation) => operation.id != operationId).toList(),
    );
    await _refreshOutboxState();
  }

  List<MoneyTransaction> get transactions => List.unmodifiable(
    [..._transactions]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
  );

  String get currency => accounts.isEmpty ? 'BDT' : accounts.first.currency;

  DateTime get _monthStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  List<MoneyTransaction> get thisMonthTransactions => _transactions
      .where((transaction) => !transaction.occurredAt.isBefore(_monthStart))
      .toList();

  int get monthExpenseMinor => thisMonthTransactions
      .where((transaction) => transaction.kind == TransactionKind.expense)
      .fold(0, (sum, transaction) => sum + transaction.amountMinor);

  int get monthIncomeMinor => thisMonthTransactions
      .where((transaction) => transaction.kind == TransactionKind.income)
      .fold(0, (sum, transaction) => sum + transaction.amountMinor);

  int get recurringExpenseMinor => thisMonthTransactions
      .where(
        (transaction) =>
            transaction.kind == TransactionKind.expense &&
            transaction.isRecurring,
      )
      .fold(0, (sum, transaction) => sum + transaction.amountMinor);

  int get dailyBurnMinor {
    final daysElapsed = math.max(1, DateTime.now().day);
    return (monthExpenseMinor / daysElapsed).round();
  }

  int get runwayDays {
    if (dailyBurnMinor <= 0) return 999;
    return (runwayBalanceMinor / dailyBurnMinor).floor();
  }

  int get runwayBalanceMinor => accounts
      .where((account) => account.includeInRunway)
      .fold(0, (sum, account) => sum + balanceFor(account.id));

  double get savingsRate {
    if (monthIncomeMinor <= 0) return 0;
    return ((monthIncomeMinor - monthExpenseMinor) / monthIncomeMinor)
        .clamp(-1, 1)
        .toDouble();
  }

  double get recurringRatio {
    if (monthExpenseMinor <= 0) return 0;
    return recurringExpenseMinor / monthExpenseMinor;
  }

  int balanceFor(String accountId) {
    final account = accounts.firstWhere((item) => item.id == accountId);
    var balance = account.openingBalanceMinor;
    for (final transaction in _transactions) {
      if (transaction.kind == TransactionKind.income &&
          transaction.accountId == accountId) {
        balance += transaction.amountMinor;
      }
      if (transaction.kind == TransactionKind.expense &&
          transaction.accountId == accountId) {
        balance -= transaction.amountMinor;
      }
      if (transaction.kind == TransactionKind.transfer) {
        if (transaction.accountId == accountId) {
          balance -= transaction.amountMinor;
        }
        if (transaction.toAccountId == accountId) {
          balance += transaction.amountMinor;
        }
      }
    }
    return balance;
  }

  List<CategorySpend> get categorySpend {
    final totals = <String, int>{};
    for (final transaction in thisMonthTransactions) {
      if (transaction.kind != TransactionKind.expense ||
          transaction.categoryId == null) {
        continue;
      }
      totals.update(
        transaction.categoryId!,
        (value) => value + transaction.amountMinor,
        ifAbsent: () => transaction.amountMinor,
      );
    }

    final total = totals.values.fold(0, (sum, amount) => sum + amount);
    final rows = totals.entries.map((entry) {
      final category = categoryById(entry.key);
      return CategorySpend(
        category,
        entry.value,
        total == 0 ? 0 : entry.value / total,
      );
    }).toList()..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    return rows;
  }

  List<CashflowPoint> get cashflow {
    final today = DateTime.now();
    final start = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 13));
    return List.generate(14, (index) {
      final day = start.add(Duration(days: index));
      final net = _transactions
          .where((transaction) {
            return transaction.occurredAt.year == day.year &&
                transaction.occurredAt.month == day.month &&
                transaction.occurredAt.day == day.day;
          })
          .fold(0, (sum, transaction) {
            return switch (transaction.kind) {
              TransactionKind.income => sum + transaction.amountMinor,
              TransactionKind.expense => sum - transaction.amountMinor,
              TransactionKind.transfer => sum,
            };
          });
      return CashflowPoint(day, net);
    });
  }

  Category categoryById(String id) {
    return _categories.firstWhere((category) => category.id == id);
  }

  Account accountById(String id) {
    return _accounts.firstWhere((account) => account.id == id);
  }

  Tag? tagById(String id) {
    for (final tag in tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  Future<void> addTransaction({
    required TransactionKind kind,
    required int amountMinor,
    required String accountId,
    required String? categoryId,
    required DateTime occurredAt,
    required String? note,
    String? toAccountId,
  }) async {
    final local = MoneyTransaction(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      amountMinor: amountMinor,
      currency: currency,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      occurredAt: occurredAt,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
    );
    _transactions.add(local);
    notifyListeners();

    if (!canSync) return;

    try {
      final saved = await MobileApiClient(
        baseUrl: baseUrl,
        bearerToken: bearerToken,
        cookieHeader: cookieHeader,
      ).createTransaction(local);
      final index = _transactions.indexWhere(
        (transaction) => transaction.id == local.id,
      );
      if (index >= 0) _transactions[index] = saved;
      syncError = null;
      await syncFromServer();
    } catch (error) {
      syncError = 'Saved locally, sync failed: $error';
      await _enqueueOutbox(_createTransactionOperation(local));
      notifyListeners();
    }
  }

  Future<TransactionSearchPage> searchTransactions(
    TransactionSearch search,
    int page,
  ) => MobileApiClient(
    baseUrl: baseUrl,
    bearerToken: bearerToken,
    cookieHeader: cookieHeader,
  ).searchTransactions(search, page);

  void updateTransaction(
    MoneyTransaction updated, {
    MoneyTransaction? original,
  }) {
    final index = _transactions.indexWhere((tx) => tx.id == updated.id);
    if (index >= 0 || original != null) {
      final baseUpdatedAt = index >= 0
          ? _transactions[index].updatedAt
          : original?.updatedAt;
      if (index >= 0) _transactions[index] = updated;
      notifyListeners();
      _queueRemoteMutation(
        (client) async => client.updateTransaction(updated),
        _outboxOperation(
          method: 'PUT',
          path: '/api/mobile/transactions/${updated.id}',
          entityType: 'transaction',
          entityId: updated.id,
          payload: {
            'id': updated.id,
            ...updated.toCreateJson(),
            '_baseUpdatedAt': baseUpdatedAt,
          },
          label: 'Update transaction',
        ),
      );
    }
  }

  void deleteTransaction(String id, {MoneyTransaction? original}) {
    MoneyTransaction? existing = original;
    for (final transaction in _transactions) {
      if (transaction.id == id) {
        existing = transaction;
        break;
      }
    }
    _transactions.removeWhere((tx) => tx.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteTransaction(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/transactions/$id',
        entityType: 'transaction',
        entityId: id,
        payload: {'_baseUpdatedAt': existing?.updatedAt},
        label: 'Delete transaction',
      ),
    );
  }

  void _queueRemoteMutation(
    Future<void> Function(MobileApiClient client) mutation,
    OutboxOperation operation,
  ) {
    if (!canSync || isSessionExpired) {
      unawaited(_enqueueOutbox(operation));
      return;
    }
    unawaited(_runRemoteMutation(mutation, operation));
  }

  Future<void> _runRemoteMutation(
    Future<void> Function(MobileApiClient client) mutation,
    OutboxOperation operation,
  ) async {
    try {
      await mutation(
        MobileApiClient(
          baseUrl: baseUrl,
          bearerToken: bearerToken,
          cookieHeader: cookieHeader,
        ),
      );
      syncError = null;
      await syncFromServer(force: true);
    } catch (error) {
      if (error is ApiException && error.statusCode == 401) {
        authError = 'Your session is no longer valid. Sign in again.';
        await expireSession(keepLocalData: true);
        return;
      }
      syncError = 'Saved locally, server update failed: $error';
      await _enqueueOutbox(operation);
      notifyListeners();
    }
  }

  OutboxOperation _outboxOperation({
    required String method,
    required String path,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required String label,
  }) {
    return OutboxOperation(
      id: '${method.toLowerCase()}-$entityType-$entityId-${DateTime.now().microsecondsSinceEpoch}',
      method: method,
      path: path,
      entityType: entityType,
      entityId: entityId,
      payload: payload,
      label: label,
      createdAt: DateTime.now(),
    );
  }

  OutboxOperation _createTransactionOperation(MoneyTransaction transaction) {
    return _outboxOperation(
      method: 'POST',
      path: '/api/mobile/transactions',
      entityType: 'transaction',
      entityId: transaction.id,
      payload: {'id': transaction.id, ...transaction.toCreateJson()},
      label: 'Create transaction',
    );
  }

  void saveAccount({
    String? id,
    required String name,
    required AccountType type,
    required int openingBalanceMinor,
    required bool includeInBurn,
    required bool includeInRunway,
  }) {
    final localId = id ?? 'acct-${DateTime.now().microsecondsSinceEpoch}';
    if (id == null) {
      _accounts.add(
        Account(
          id: localId,
          name: name,
          type: type,
          currency: currency,
          openingBalanceMinor: openingBalanceMinor,
          includeInBurn: includeInBurn,
          includeInRunway: includeInRunway,
        ),
      );
    } else {
      final index = _accounts.indexWhere((account) => account.id == id);
      if (index >= 0) {
        _accounts[index] = _accounts[index].copyWith(
          name: name,
          type: type,
          openingBalanceMinor: openingBalanceMinor,
          includeInBurn: includeInBurn,
          includeInRunway: includeInRunway,
        );
      }
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveAccount(
        id: id,
        name: name,
        type: type,
        currency: currency,
        openingBalanceMinor: openingBalanceMinor,
        includeInBurn: includeInBurn,
        includeInRunway: includeInRunway,
      ),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null ? '/api/mobile/accounts' : '/api/mobile/accounts/$id',
        entityType: 'account',
        entityId: localId,
        payload: {
          'name': name,
          'type': accountTypeToApi(type),
          if (id == null) 'currency': currency,
          'openingBalance': openingBalanceMinor,
          'includeInBurn': includeInBurn,
          'includeInRunway': includeInRunway,
        },
        label: id == null ? 'Create account' : 'Update account',
      ),
    );
  }

  void removeAccount(String id) {
    _accounts.removeWhere((account) => account.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteAccount(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/accounts/$id',
        entityType: 'account',
        entityId: id,
        payload: const {},
        label: 'Delete account',
      ),
    );
  }

  void saveCategory({
    String? id,
    required String name,
    required CategoryNature nature,
    required Color color,
  }) {
    final localId = id ?? 'cat-${DateTime.now().microsecondsSinceEpoch}';
    if (id == null) {
      _categories.add(
        Category(
          id: localId,
          name: name,
          nature: nature,
          color: color,
          icon: Icons.category_outlined,
        ),
      );
    } else {
      final index = _categories.indexWhere((category) => category.id == id);
      if (index >= 0) {
        _categories[index] = _categories[index].copyWith(
          name: name,
          nature: nature,
          color: color,
        );
      }
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) =>
          client.saveCategory(id: id, name: name, nature: nature, color: color),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null
            ? '/api/mobile/categories'
            : '/api/mobile/categories/$id',
        entityType: 'category',
        entityId: localId,
        payload: {
          'name': name,
          'nature': categoryNatureToApi(nature),
          'color': colorToHex(color),
          'icon': 'circle',
        },
        label: id == null ? 'Create category' : 'Update category',
      ),
    );
  }

  void removeCategory(String id) {
    _categories.removeWhere((category) => category.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteCategory(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/categories/$id',
        entityType: 'category',
        entityId: id,
        payload: const {},
        label: 'Delete category',
      ),
    );
  }

  int spentForCategoryThisMonth(String categoryId) {
    return thisMonthTransactions
        .where(
          (tx) =>
              tx.kind == TransactionKind.expense && tx.categoryId == categoryId,
        )
        .fold(0, (sum, tx) => sum + tx.amountMinor);
  }

  void saveBudget({
    String? id,
    required String categoryId,
    required int amountMinor,
  }) {
    final item = Budget(
      id: id ?? 'budget-${DateTime.now().microsecondsSinceEpoch}',
      categoryId: categoryId,
      amountMinor: amountMinor,
      currency: currency,
    );
    final index = budgets.indexWhere((budget) => budget.id == item.id);
    if (index >= 0) {
      budgets[index] = item;
    } else {
      budgets.add(item);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveBudget(
        categoryId: categoryId,
        amountMinor: amountMinor,
        currency: currency,
      ),
      _outboxOperation(
        method: 'POST',
        path: '/api/mobile/budgets',
        entityType: 'budget',
        entityId: categoryId,
        payload: {
          'categoryId': categoryId,
          'amount': amountMinor,
          'currency': currency,
        },
        label: 'Set budget',
      ),
    );
  }

  void removeBudget(String id) {
    Budget? budget;
    for (final item in budgets) {
      if (item.id == id) {
        budget = item;
        break;
      }
    }
    budgets.removeWhere((budget) => budget.id == id);
    notifyListeners();
    if (budget != null) {
      final categoryId = budget.categoryId;
      _queueRemoteMutation(
        (client) => client.deleteBudget(categoryId),
        _outboxOperation(
          method: 'DELETE',
          path: '/api/mobile/budgets/$categoryId',
          entityType: 'budget',
          entityId: categoryId,
          payload: const {},
          label: 'Delete budget',
        ),
      );
    }
  }

  void saveRecurringRule({
    String? id,
    required String label,
    required int amountMinor,
    required String accountId,
    required String categoryId,
    required String cadence,
    required TransactionKind kind,
  }) {
    final localId = id ?? 'rule-${DateTime.now().microsecondsSinceEpoch}';
    final item = RecurringRule(
      id: localId,
      label: label,
      amountMinor: amountMinor,
      accountId: accountId,
      categoryId: categoryId,
      cadence: cadence,
      kind: kind,
    );
    final index = recurringRules.indexWhere((rule) => rule.id == item.id);
    if (index >= 0) {
      recurringRules[index] = item;
    } else {
      recurringRules.add(item);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveRecurringRule(item, currency),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null
            ? '/api/mobile/recurring'
            : '/api/mobile/recurring/$id',
        entityType: 'recurring',
        entityId: localId,
        payload: {
          'label': label,
          'amount': amountMinor,
          'currency': currency,
          'accountId': accountId,
          'categoryId': categoryId,
          'kind': transactionKindToApi(kind),
          'cadence': cadence,
          'dayOfMonth': DateTime.now().day,
          'dayOfWeek': null,
          'startDate': DateTime.now().toUtc().toIso8601String(),
          'endDate': null,
        },
        label: id == null ? 'Create recurring rule' : 'Update recurring rule',
      ),
    );
  }

  void toggleRecurringRule(String id) {
    final index = recurringRules.indexWhere((rule) => rule.id == id);
    if (index >= 0) {
      final old = recurringRules[index];
      recurringRules[index] = RecurringRule(
        id: old.id,
        label: old.label,
        amountMinor: old.amountMinor,
        accountId: old.accountId,
        categoryId: old.categoryId,
        cadence: old.cadence,
        kind: old.kind,
        paused: !old.paused,
      );
      notifyListeners();
      _queueRemoteMutation(
        (client) => client.saveRecurringRule(recurringRules[index], currency),
        _outboxOperation(
          method: 'PUT',
          path: '/api/mobile/recurring/$id',
          entityType: 'recurring',
          entityId: id,
          payload: {
            'pausedAt': recurringRules[index].paused
                ? DateTime.now().toUtc().toIso8601String()
                : null,
          },
          label: 'Toggle recurring rule',
        ),
      );
    }
  }

  void removeRecurringRule(String id) {
    recurringRules.removeWhere((rule) => rule.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteRecurringRule(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/recurring/$id',
        entityType: 'recurring',
        entityId: id,
        payload: const {},
        label: 'Delete recurring rule',
      ),
    );
  }

  void saveGoal({
    String? id,
    required String label,
    required int targetMinor,
    required int savedMinor,
  }) {
    final localId = id ?? 'goal-${DateTime.now().microsecondsSinceEpoch}';
    final item = Goal(
      id: localId,
      label: label,
      targetMinor: targetMinor,
      savedMinor: savedMinor,
      currency: currency,
      targetDate: DateTime.now().add(const Duration(days: 180)),
    );
    final index = goals.indexWhere((goal) => goal.id == item.id);
    if (index >= 0) {
      goals[index] = item;
    } else {
      goals.add(item);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveGoal(item),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null ? '/api/mobile/goals' : '/api/mobile/goals/$id',
        entityType: 'goal',
        entityId: localId,
        payload: {
          'label': item.label,
          'targetAmount': item.targetMinor,
          'currency': item.currency,
          'targetDate': item.targetDate.toUtc().toIso8601String(),
          'accountId': null,
        },
        label: id == null ? 'Create goal' : 'Update goal',
      ),
    );
  }

  void removeGoal(String id) {
    goals.removeWhere((goal) => goal.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteGoal(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/goals/$id',
        entityType: 'goal',
        entityId: id,
        payload: const {},
        label: 'Delete goal',
      ),
    );
  }

  void saveSubscription({
    String? id,
    required String service,
    required int amountMinor,
    required String accountId,
    required String categoryId,
    required String cadence,
  }) {
    final localId = id ?? 'sub-${DateTime.now().microsecondsSinceEpoch}';
    final item = SubscriptionItem(
      id: localId,
      service: service,
      amountMinor: amountMinor,
      accountId: accountId,
      categoryId: categoryId,
      cadence: cadence,
      nextRenewalAt: DateTime.now().add(const Duration(days: 30)),
    );
    final index = subscriptions.indexWhere((sub) => sub.id == item.id);
    if (index >= 0) {
      subscriptions[index] = item;
    } else {
      subscriptions.add(item);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveSubscription(item, currency),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null
            ? '/api/mobile/subscriptions'
            : '/api/mobile/subscriptions/$id',
        entityType: 'subscription',
        entityId: localId,
        payload: {
          'service': item.service,
          'amount': item.amountMinor,
          'currency': currency,
          'cadence': item.cadence,
          'accountId': item.accountId,
          'categoryId': item.categoryId,
          'nextRenewalAt': item.nextRenewalAt.toUtc().toIso8601String(),
        },
        label: id == null ? 'Create subscription' : 'Update subscription',
      ),
    );
  }

  void removeSubscription(String id) {
    subscriptions.removeWhere((sub) => sub.id == id);
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteSubscription(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/subscriptions/$id',
        entityType: 'subscription',
        entityId: id,
        payload: const {},
        label: 'Delete subscription',
      ),
    );
  }

  void saveTag({String? id, required String name, required Color color}) {
    final localId = id ?? 'tag-${DateTime.now().microsecondsSinceEpoch}';
    final item = Tag(id: localId, name: name, color: color);
    final index = tags.indexWhere((tag) => tag.id == localId);
    if (index >= 0) {
      tags[index] = item;
    } else {
      tags.add(item);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.saveTag(id: id, name: name, color: color),
      _outboxOperation(
        method: id == null ? 'POST' : 'PUT',
        path: id == null ? '/api/mobile/tags' : '/api/mobile/tags/$id',
        entityType: 'tag',
        entityId: localId,
        payload: {'name': name, 'color': colorToHex(color)},
        label: id == null ? 'Create tag' : 'Update tag',
      ),
    );
  }

  void removeTag(String id) {
    tags.removeWhere((tag) => tag.id == id);
    for (final entry in transactionTags.entries) {
      entry.value.remove(id);
    }
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.deleteTag(id),
      _outboxOperation(
        method: 'DELETE',
        path: '/api/mobile/tags/$id',
        entityType: 'tag',
        entityId: id,
        payload: const {},
        label: 'Delete tag',
      ),
    );
  }

  void setTransactionTags(String transactionId, List<String> tagIds) {
    transactionTags[transactionId] = [...tagIds];
    notifyListeners();
    _queueRemoteMutation(
      (client) => client.setTransactionTags(transactionId, tagIds),
      _outboxOperation(
        method: 'PUT',
        path: '/api/mobile/transactions/$transactionId/tags',
        entityType: 'transactionTags',
        entityId: transactionId,
        payload: {'tagIds': tagIds},
        label: 'Update transaction tags',
      ),
    );
  }

  Future<String> exportFromServer(String format) async {
    if (!canSync || isSessionExpired) return exportMarkdown();
    return MobileApiClient(
      baseUrl: baseUrl,
      bearerToken: bearerToken,
      cookieHeader: cookieHeader,
    ).exportData(
      start: DateTime.now().subtract(const Duration(days: 30)),
      end: DateTime.now(),
      format: format,
    );
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  String exportMarkdown() {
    final largest = transactions
        .where((transaction) => transaction.kind == TransactionKind.expense)
        .take(8)
        .map((transaction) {
          final category = transaction.categoryId == null
              ? 'Transfer'
              : categoryById(transaction.categoryId!).name;
          return '- ${shortDate(transaction.occurredAt)} | $category | '
              '${formatMoney(transaction.amountMinor, transaction.currency)}'
              '${transaction.note == null ? '' : ' | ${transaction.note}'}';
        })
        .join('\n');

    return '''
# Burnrate Export

## 1. TL;DR
Runway is $runwayDays days. Monthly burn is ${formatMoney(monthExpenseMinor, currency)} and savings rate is ${(savingsRate * 100).round()}%.

## 2. Headline Metrics
- Runway balance: ${formatMoney(runwayBalanceMinor, currency)}
- Daily burn: ${formatMoney(dailyBurnMinor, currency)}
- Monthly income: ${formatMoney(monthIncomeMinor, currency)}
- Recurring ratio: ${(recurringRatio * 100).round()}%

## 3. Accounts Snapshot
${accounts.map((account) => '- ${account.name}: ${formatMoney(balanceFor(account.id), account.currency)}').join('\n')}

## 4. Category Breakdown
${categorySpend.map((row) => '- ${row.category.name}: ${formatMoney(row.amountMinor, currency)} (${(row.percent * 100).round()}%)').join('\n')}

## 5. Top Transactions
$largest

## 6. Prompt
You are a calm financial coach. Use only the figures above. Give me three observations, one 30-day behavior change, and one thing I should not cut.
''';
  }
}
