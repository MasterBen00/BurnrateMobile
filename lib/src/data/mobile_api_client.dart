import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../domain/models.dart';
import '../domain/transaction_search.dart';
import 'bootstrap_payload.dart';

class MobileApiClient {
  const MobileApiClient({
    required this.baseUrl,
    required this.bearerToken,
    this.cookieHeader = '',
  });

  final String baseUrl;
  final String bearerToken;
  final String cookieHeader;

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}$path');

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (bearerToken.trim().isNotEmpty)
      'Authorization': 'Bearer ${bearerToken.trim()}',
    if (cookieHeader.trim().isNotEmpty) 'Cookie': cookieHeader.trim(),
  };

  Future<BootstrapPayload> bootstrap() async {
    final response = await http.get(
      _uri('/api/mobile/bootstrap'),
      headers: _headers,
    );
    return _decodeBootstrap(response);
  }

  Future<TransactionSearchPage> searchTransactions(
    TransactionSearch search,
    int page,
  ) async {
    final response = await http
        .get(
          _uri(
            '/api/mobile/transactions',
          ).replace(queryParameters: search.queryParameters(page)),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 12));
    final json = _decodeObject(response);
    return TransactionSearchPage(
      transactions: (json['transactions'] as List<dynamic>)
          .map((row) => MoneyTransaction.fromJson(row as Map<String, dynamic>))
          .toList(),
      tags: (json['transactionTags'] as Map<String, dynamic>).map(
        (id, tags) => MapEntry(id, List<String>.from(tags as List<dynamic>)),
      ),
      nextPage: json['nextPage'] as int?,
    );
  }

  Future<void> requestLoginCode(String email) async {
    final response = await http.post(
      _uri('/api/mobile/auth/request-code'),
      headers: _headers,
      body: jsonEncode({'email': email}),
    );
    _decodeObject(response);
  }

  Future<MobileSessionResult> verifyLoginCode({
    required String email,
    required String code,
  }) async {
    final response = await http.post(
      _uri('/api/mobile/auth/verify-code'),
      headers: _headers,
      body: jsonEncode({'email': email, 'code': code}),
    );
    final json = _decodeObject(response);
    return MobileSessionResult(
      token: json['token'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      user: MobileUserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Future<MoneyTransaction> createTransaction(
    MoneyTransaction transaction,
  ) async {
    final response = await http.post(
      _uri('/api/mobile/transactions'),
      headers: _headers,
      body: jsonEncode(transaction.toCreateJson()),
    );
    final json = _decodeObject(response);
    return MoneyTransaction.fromJson(
      json['transaction'] as Map<String, dynamic>,
    );
  }

  Future<MoneyTransaction> updateTransaction(
    MoneyTransaction transaction,
  ) async {
    final response = await http.put(
      _uri('/api/mobile/transactions/${transaction.id}'),
      headers: _headers,
      body: jsonEncode(transaction.toCreateJson()),
    );
    final json = _decodeObject(response);
    return MoneyTransaction.fromJson(
      json['transaction'] as Map<String, dynamic>,
    );
  }

  Future<void> deleteTransaction(String id) async {
    await _sendJson('DELETE', '/api/mobile/transactions/$id');
  }

  Future<void> replayOutboxOperation(OutboxOperation operation) async {
    await _sendJson(operation.method, operation.path, operation.payload);
  }

  Future<void> saveAccount({
    String? id,
    required String name,
    required AccountType type,
    required String currency,
    required int openingBalanceMinor,
    required bool includeInBurn,
    required bool includeInRunway,
  }) async {
    final body = {
      'name': name,
      'type': accountTypeToApi(type),
      if (id == null) 'currency': currency,
      'openingBalance': openingBalanceMinor,
      'includeInBurn': includeInBurn,
      'includeInRunway': includeInRunway,
    };
    await _sendJson(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/mobile/accounts' : '/api/mobile/accounts/$id',
      body,
    );
  }

  Future<void> deleteAccount(String id) async {
    await _sendJson('DELETE', '/api/mobile/accounts/$id');
  }

  Future<void> saveCategory({
    String? id,
    required String name,
    required CategoryNature nature,
    required Color color,
  }) async {
    await _sendJson(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/mobile/categories' : '/api/mobile/categories/$id',
      {
        'name': name,
        'nature': categoryNatureToApi(nature),
        'color': colorToHex(color),
        'icon': 'circle',
      },
    );
  }

  Future<void> deleteCategory(String id) async {
    await _sendJson('DELETE', '/api/mobile/categories/$id');
  }

  Future<void> saveBudget({
    required String categoryId,
    required int amountMinor,
    required String currency,
  }) async {
    await _sendJson('POST', '/api/mobile/budgets', {
      'categoryId': categoryId,
      'amount': amountMinor,
      'currency': currency,
    });
  }

  Future<void> deleteBudget(String categoryId) async {
    await _sendJson('DELETE', '/api/mobile/budgets/$categoryId');
  }

  Future<void> saveRecurringRule(RecurringRule rule, String currency) async {
    await _sendJson(
      rule.id.startsWith('rule-') ? 'POST' : 'PUT',
      rule.id.startsWith('rule-')
          ? '/api/mobile/recurring'
          : '/api/mobile/recurring/${rule.id}',
      {
        'label': rule.label,
        'amount': rule.amountMinor,
        'currency': currency,
        'accountId': rule.accountId,
        'categoryId': rule.categoryId,
        'kind': transactionKindToApi(rule.kind),
        'cadence': rule.cadence,
        'dayOfMonth': DateTime.now().day,
        'dayOfWeek': null,
        'startDate': DateTime.now().toUtc().toIso8601String(),
        'endDate': null,
        if (!rule.id.startsWith('rule-'))
          'pausedAt': rule.paused
              ? DateTime.now().toUtc().toIso8601String()
              : null,
      },
    );
  }

  Future<void> deleteRecurringRule(String id) async {
    await _sendJson('DELETE', '/api/mobile/recurring/$id');
  }

  Future<void> saveGoal(Goal goal, {String? accountId}) async {
    await _sendJson(
      goal.id.startsWith('goal-') ? 'POST' : 'PUT',
      goal.id.startsWith('goal-')
          ? '/api/mobile/goals'
          : '/api/mobile/goals/${goal.id}',
      {
        'label': goal.label,
        'targetAmount': goal.targetMinor,
        'currency': goal.currency,
        'targetDate': goal.targetDate.toUtc().toIso8601String(),
        'accountId': accountId,
      },
    );
  }

  Future<void> deleteGoal(String id) async {
    await _sendJson('DELETE', '/api/mobile/goals/$id');
  }

  Future<void> saveSubscription(SubscriptionItem sub, String currency) async {
    await _sendJson(
      sub.id.startsWith('sub-') ? 'POST' : 'PUT',
      sub.id.startsWith('sub-')
          ? '/api/mobile/subscriptions'
          : '/api/mobile/subscriptions/${sub.id}',
      {
        'service': sub.service,
        'amount': sub.amountMinor,
        'currency': currency,
        'cadence': sub.cadence,
        'accountId': sub.accountId,
        'categoryId': sub.categoryId,
        'nextRenewalAt': sub.nextRenewalAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> deleteSubscription(String id) async {
    await _sendJson('DELETE', '/api/mobile/subscriptions/$id');
  }

  Future<void> saveTag({
    String? id,
    required String name,
    required Color color,
  }) async {
    await _sendJson(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/mobile/tags' : '/api/mobile/tags/$id',
      {'name': name, 'color': colorToHex(color)},
    );
  }

  Future<void> deleteTag(String id) async {
    await _sendJson('DELETE', '/api/mobile/tags/$id');
  }

  Future<void> setTransactionTags(
    String transactionId,
    List<String> tagIds,
  ) async {
    await _sendJson('PUT', '/api/mobile/transactions/$transactionId/tags', {
      'tagIds': tagIds,
    });
  }

  Future<String> exportData({
    required DateTime start,
    required DateTime end,
    required String format,
  }) async {
    final json = await _sendJson('POST', '/api/mobile/exports', {
      'range': {
        'start': start.toUtc().toIso8601String(),
        'end': end.toUtc().toIso8601String(),
      },
      'format': format,
      'modelTarget': 'general',
      'intent': 'mobile-export',
    });
    final artifact = json['artifact'];
    if (artifact is String) return artifact;
    return const JsonEncoder.withIndent('  ').convert(artifact);
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = _uri(path);
    final request = http.Request(method, uri)..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return _decodeObject(response);
  }

  BootstrapPayload _decodeBootstrap(http.Response response) {
    final json = _decodeObject(response);
    return BootstrapPayload.fromJson(json);
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final body = response.body.trim().isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        body['error'] as String? ?? 'Sync failed.',
        statusCode: response.statusCode,
      );
    }
    return body;
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
