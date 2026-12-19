import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../features/accounts/accounts_screen.dart';
import '../../features/planning/planning_screens.dart';
import '../../domain/models.dart';
import '../../domain/transaction_search.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _note = TextEditingController();
  String? _accountId;
  String? _categoryId;
  DateTime? _from;
  DateTime? _to;
  final _online = <String, MoneyTransaction>{};
  final _onlineTags = <String, List<String>>{};
  int? _nextPage = 1;
  int _request = 0;
  bool _loading = false;
  bool _failed = false;
  (String, String, String)? _session;

  TransactionSearch get _search => TransactionSearch(
    text: _note.text,
    accountId: _accountId,
    categoryId: _categoryId,
    from: _from,
    to: _to,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  (String, String, String) _credentials(BurnrateStore store) =>
      (store.baseUrl, store.bearerToken, store.cookieHeader);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final credentials = _credentials(AppScope.of(context));
    if (_session != credentials) {
      _session = credentials;
      _resetOnline();
    }
  }

  void _resetOnline() {
    _request++;
    _online.clear();
    _onlineTags.clear();
    _nextPage = 1;
    _failed = false;
    _loading = false;
  }

  Future<void> _loadOnline(BurnrateStore store) async {
    final page = _nextPage;
    if (page == null || _loading || !store.canSync || store.isSessionExpired) {
      return;
    }
    final request = ++_request;
    final credentials = _credentials(store);
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final result = await store.searchTransactions(_search, page);
      if (!mounted ||
          request != _request ||
          credentials != _credentials(store)) {
        return;
      }
      setState(() {
        _online.addEntries(
          result.transactions.map((row) => MapEntry(row.id, row)),
        );
        _onlineTags.addAll(result.tags);
        _nextPage = result.nextPage;
        _loading = false;
      });
    } catch (_) {
      if (!mounted ||
          request != _request ||
          credentials != _credentials(store)) {
        return;
      }
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : null,
      helpText: 'Transaction dates (UTC)',
    );
    if (!mounted || range == null) return;
    setState(() {
      _from = range.start;
      _to = range.end;
      _resetOnline();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final cached = store.transactions;
    final local = {for (final item in cached) item.id: item};
    final merged = {..._online, ...local};
    for (final operation in store.pendingOutbox) {
      if (operation.entityType == 'transaction' &&
          operation.method == 'DELETE') {
        merged.remove(operation.entityId);
      }
    }
    final search = _search;
    final rows = merged.values.where(search.matches).toList()
      ..sort((a, b) {
        final date = b.occurredAt.compareTo(a.occurredAt);
        return date != 0 ? date : b.id.compareTo(a.id);
      });
    final onlineAvailable = store.canSync && !store.isSessionExpired;

    return AppPage(
      title: 'Transactions',
      subtitle: 'Review, edit, or delete ledger entries.',
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  TextField(
                    controller: _note,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Search transaction notes',
                      prefixIcon: Icon(Icons.search),
                      counterText: '',
                    ),
                    onChanged: (_) => setState(_resetOnline),
                    onSubmitted: (_) => _loadOnline(store),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _filterSelect('Account', _accountId, [
                          for (final account in store.accounts)
                            (account.id, account.name),
                        ], (id) => _accountId = id),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _filterSelect('Category', _categoryId, [
                          for (final category in store.categories)
                            (category.id, category.name),
                        ], (id) => _categoryId = id),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickDates,
                        icon: const Icon(Icons.date_range_outlined),
                        label: Text(
                          _from == null
                              ? 'All dates'
                              : '${MaterialLocalizations.of(context).formatCompactDate(_from!)} – '
                                    '${MaterialLocalizations.of(context).formatCompactDate(_to!)}',
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setState(() {
                          _note.clear();
                          _accountId = _categoryId = null;
                          _from = _to = null;
                          _resetOnline();
                        }),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  if (onlineAvailable && (_nextPage == 1 || _failed))
                    OutlinedButton(
                      onPressed: _loading ? null : () => _loadOnline(store),
                      child: Text(
                        _loading ? 'Searching…' : 'Search all online history',
                      ),
                    ),
                  if (_failed)
                    const Text(
                      'Online history is unavailable. Showing results already loaded.',
                    ),
                  if (rows.isEmpty && !_loading)
                    Text(
                      _nextPage == 1
                          ? 'No matching cached transactions.'
                          : 'No matching transactions.',
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemBuilder: (context, index) {
                final transaction = rows[index];
                final onlineTags = local.containsKey(transaction.id)
                    ? null
                    : _onlineTags[transaction.id] ?? const <String>[];
                return TransactionTile(
                  transaction: transaction,
                  tagIds: onlineTags,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: paper,
                    builder: (context) => TransactionEditorSheet(
                      transaction: transaction,
                      store: store,
                      initialTagIds: onlineTags,
                      onChange: (updated, tags) {
                        if (!mounted) return;
                        setState(() {
                          if (updated == null) {
                            _online.remove(transaction.id);
                          } else if (_online.containsKey(transaction.id)) {
                            _online[transaction.id] = updated;
                            _onlineTags[transaction.id] = tags;
                          }
                        });
                      },
                    ),
                  ),
                );
              },
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: border),
              itemCount: rows.length,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child:
                  onlineAvailable &&
                      _nextPage != null &&
                      _nextPage! > 1 &&
                      !_failed
                  ? Center(
                      child: TextButton(
                        onPressed: _loading ? null : () => _loadOnline(store),
                        child: Text(_loading ? 'Loading…' : 'Load more'),
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterSelect(
    String label,
    String? selected,
    List<(String, String)> options,
    ValueChanged<String?> onChange,
  ) {
    final value = options.any((option) => option.$1 == selected)
        ? selected
        : null;
    return DropdownButtonFormField<String>(
      key: ValueKey((label, value)),
      initialValue: value ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        for (final (id, name) in options)
          DropdownMenuItem(
            value: id,
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) => setState(() {
        onChange(id == '' ? null : id);
        _resetOnline();
      }),
    );
  }
}

class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class TransactionEditorSheet extends StatefulWidget {
  const TransactionEditorSheet({
    super.key,
    required this.transaction,
    required this.store,
    this.initialTagIds,
    this.onChange,
  });

  final MoneyTransaction transaction;
  final BurnrateStore store;
  final List<String>? initialTagIds;
  final void Function(MoneyTransaction?, List<String>)? onChange;

  @override
  State<TransactionEditorSheet> createState() => _TransactionEditorSheetState();
}

class _TransactionEditorSheetState extends State<TransactionEditorSheet> {
  late TransactionKind _kind;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _accountId;
  late String? _categoryId;
  late final Set<String> _tagIds;

  @override
  void initState() {
    super.initState();
    _kind = widget.transaction.kind;
    _amount = TextEditingController(
      text: (widget.transaction.amountMinor / 100).toStringAsFixed(2),
    );
    _note = TextEditingController(text: widget.transaction.note ?? '');
    _accountId = widget.transaction.accountId;
    _categoryId = widget.transaction.categoryId;
    _tagIds = {
      ...(widget.initialTagIds ??
          widget.store.transactionTags[widget.transaction.id] ??
          const []),
    };
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.store.categories
        .where(
          (category) => _kind == TransactionKind.income
              ? category.nature == CategoryNature.income
              : category.nature != CategoryNature.income,
        )
        .toList();

    return EditorScaffold(
      title: 'Edit transaction',
      child: Column(
        children: [
          SegmentedButton<TransactionKind>(
            selected: {_kind},
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: TransactionKind.expense,
                label: Text('Expense'),
              ),
              ButtonSegment(
                value: TransactionKind.income,
                label: Text('Income'),
              ),
              ButtonSegment(
                value: TransactionKind.transfer,
                label: Text('Transfer'),
              ),
            ],
            onSelectionChanged: (value) => setState(() => _kind = value.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _accountId,
            decoration: const InputDecoration(labelText: 'Account'),
            items: [
              if (widget.store.accounts.every(
                (account) => account.id != _accountId,
              ))
                DropdownMenuItem(
                  value: _accountId,
                  child: const Text('Archived account'),
                ),
              ...widget.store.accounts.map(
                (account) => DropdownMenuItem(
                  value: account.id,
                  child: Text(account.name),
                ),
              ),
            ],
            onChanged: (value) =>
                setState(() => _accountId = value ?? _accountId),
          ),
          if (_kind != TransactionKind.transfer) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: categories.any((c) => c.id == _categoryId)
                  ? _categoryId
                  : categories.isEmpty
                  ? null
                  : categories.first.id,
              decoration: const InputDecoration(labelText: 'Category'),
              items: categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _categoryId = value),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note'),
          ),
          if (widget.store.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in widget.store.tags)
                    FilterChip(
                      selected: _tagIds.contains(tag.id),
                      label: Text(tag.name),
                      avatar: CircleAvatar(
                        backgroundColor: tag.color,
                        radius: 7,
                      ),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _tagIds.add(tag.id);
                        } else {
                          _tagIds.remove(tag.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: 'Delete',
                onPressed: () async {
                  if (await confirmDestructive(
                    context,
                    'Delete transaction?',
                    'This queues a delete for web and mobile sync.',
                  )) {
                    widget.store.deleteTransaction(
                      widget.transaction.id,
                      original: widget.transaction,
                    );
                    widget.onChange?.call(null, const []);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) return;
    final updated = widget.transaction.copyWith(
      kind: _kind,
      amountMinor: (amount * 100).round(),
      accountId: _accountId,
      categoryId: _kind == TransactionKind.transfer ? null : _categoryId,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    widget.store.updateTransaction(updated, original: widget.transaction);
    final tags = _tagIds.toList();
    widget.store.setTransactionTags(updated.id, tags);
    widget.onChange?.call(updated, tags);
    Navigator.pop(context);
  }
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionKind _kind = TransactionKind.expense;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    _accountId ??= store.accounts.first.id;
    _toAccountId ??= store.accounts.length > 1 ? store.accounts[1].id : null;
    _categoryId ??= store.categories
        .firstWhere((category) => category.nature != CategoryNature.income)
        .id;

    final categories = store.categories.where((category) {
      if (_kind == TransactionKind.income) {
        return category.nature == CategoryNature.income;
      }
      return category.nature != CategoryNature.income;
    }).toList();

    return AppPage(
      title: 'Quick add',
      subtitle: 'Built for the sub-3-second expense log.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(title: 'Manage', trailing: 'Tools'),
                const SizedBox(height: 8),
                FeatureButton(
                  icon: Icons.category_outlined,
                  label: 'Categories',
                  onTap: () => _open(context, const CategoriesScreen()),
                ),
                FeatureButton(
                  icon: Icons.savings_outlined,
                  label: 'Budgets',
                  onTap: () => _open(context, const BudgetsScreen()),
                ),
                FeatureButton(
                  icon: Icons.autorenew,
                  label: 'Recurring rules',
                  onTap: () => _open(context, const RecurringRulesScreen()),
                ),
                FeatureButton(
                  icon: Icons.flag_outlined,
                  label: 'Goals',
                  onTap: () => _open(context, const GoalsScreen()),
                ),
                FeatureButton(
                  icon: Icons.subscriptions_outlined,
                  label: 'Subscriptions',
                  onTap: () => _open(context, const SubscriptionsScreen()),
                ),
                FeatureButton(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () => _open(context, const SettingsScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<TransactionKind>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionKind.expense,
                      icon: Icon(Icons.remove_circle_outline),
                      label: Text('Expense'),
                    ),
                    ButtonSegment(
                      value: TransactionKind.income,
                      icon: Icon(Icons.add_circle_outline),
                      label: Text('Income'),
                    ),
                    ButtonSegment(
                      value: TransactionKind.transfer,
                      icon: Icon(Icons.swap_horiz),
                      label: Text('Transfer'),
                    ),
                  ],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: (value) {
                    setState(() {
                      _kind = value.first;
                      if (_kind == TransactionKind.income) {
                        _categoryId = store.categories
                            .firstWhere(
                              (c) => c.nature == CategoryNature.income,
                            )
                            .id;
                      } else {
                        _categoryId = store.categories
                            .firstWhere(
                              (c) => c.nature != CategoryNature.income,
                            )
                            .id;
                      }
                    });
                  },
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _amountController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(fontSize: 30),
                  decoration: InputDecoration(
                    labelText: 'Amount (${store.currency})',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _accountId,
                  decoration: const InputDecoration(
                    labelText: 'From account',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  items: store.accounts
                      .map(
                        (account) => DropdownMenuItem(
                          value: account.id,
                          child: Text(account.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _accountId = value),
                ),
                const SizedBox(height: 12),
                if (_kind == TransactionKind.transfer)
                  DropdownButtonFormField<String>(
                    initialValue: _toAccountId == _accountId
                        ? store.accounts
                              .firstWhere((account) => account.id != _accountId)
                              .id
                        : _toAccountId,
                    decoration: const InputDecoration(
                      labelText: 'To account',
                      prefixIcon: Icon(Icons.move_down_outlined),
                    ),
                    items: store.accounts
                        .where((account) => account.id != _accountId)
                        .map(
                          (account) => DropdownMenuItem(
                            value: account.id,
                            child: Text(account.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _toAccountId = value),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : categories.first.id,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category.id,
                            child: Row(
                              children: [
                                Icon(category.icon, color: category.color),
                                const SizedBox(width: 8),
                                Text(category.name),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Note',
                    prefixIcon: Icon(Icons.edit_note_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => _save(store),
                    icon: const Icon(Icons.check),
                    label: const Text('Add transaction'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BurnrateStore store) async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a positive amount.')));
      return;
    }

    final toAccount = _kind == TransactionKind.transfer
        ? (_toAccountId == _accountId
              ? store.accounts
                    .firstWhere((account) => account.id != _accountId)
                    .id
              : _toAccountId)
        : null;

    await store.addTransaction(
      kind: _kind,
      amountMinor: (amount * 100).round(),
      accountId: _accountId!,
      toAccountId: toAccount,
      categoryId: _kind == TransactionKind.transfer ? null : _categoryId,
      occurredAt: DateTime.now(),
      note: _noteController.text,
    );
    if (!mounted) return;
    _amountController.clear();
    _noteController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added ${kindLabel(_kind).toLowerCase()}.')),
    );
    widget.onSaved();
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}
