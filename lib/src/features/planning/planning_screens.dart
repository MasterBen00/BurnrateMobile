import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../features/accounts/accounts_screen.dart';
import '../../domain/models.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class FeatureButton extends StatelessWidget {
  const FeatureButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: ink),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return AppPage(
      title: 'Categories',
      subtitle: 'Manage spending groups and analyzer nature.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          OutlinedButton.icon(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: paper,
              builder: (_) => CategoryEditorSheet(store: store),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add category'),
          ),
          const SizedBox(height: 12),
          for (final category in store.categories) ...[
            CardShell(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(category.icon, color: category.color),
                title: Text(category.name),
                subtitle: Text(categoryNatureToApi(category.nature)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: paper,
                  builder: (_) =>
                      CategoryEditorSheet(store: store, category: category),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class CategoryEditorSheet extends StatefulWidget {
  const CategoryEditorSheet({super.key, required this.store, this.category});
  final BurnrateStore store;
  final Category? category;

  @override
  State<CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<CategoryEditorSheet> {
  late final TextEditingController _name;
  late CategoryNature _nature;
  Color _color = emerald;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _nature = widget.category?.nature ?? CategoryNature.discretionary;
    _color = widget.category?.color ?? emerald;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const colors = [emerald, amber, rose, blue, violet];
    return EditorScaffold(
      title: widget.category == null ? 'Add category' : 'Edit category',
      child: Column(
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CategoryNature>(
            initialValue: _nature,
            decoration: const InputDecoration(labelText: 'Nature'),
            items: CategoryNature.values
                .map(
                  (nature) => DropdownMenuItem(
                    value: nature,
                    child: Text(categoryNatureToApi(nature)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _nature = value ?? _nature),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final color in colors)
                ChoiceChip(
                  label: const Text(''),
                  selected: _color == color,
                  avatar: CircleAvatar(backgroundColor: color),
                  onSelected: (_) => setState(() => _color = color),
                ),
            ],
          ),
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
              if (widget.category != null) ...[
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: () async {
                    final txCount = widget.store.transactions
                        .where((tx) => tx.categoryId == widget.category!.id)
                        .length;
                    if (await confirmDestructive(
                      context,
                      'Archive category?',
                      'This archives the category after sync. $txCount transaction${txCount == 1 ? '' : 's'} reference it.',
                    )) {
                      widget.store.removeCategory(widget.category!.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  icon: const Icon(Icons.archive_outlined),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _save() {
    widget.store.saveCategory(
      id: widget.category?.id,
      name: _name.text.trim().isEmpty ? 'Category' : _name.text.trim(),
      nature: _nature,
      color: _color,
    );
    Navigator.pop(context);
  }
}

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return PlanningListScreen(
      title: 'Budgets',
      subtitle: 'Monthly category caps.',
      addLabel: 'Add budget',
      onAdd: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: paper,
        builder: (_) => BudgetEditorSheet(store: store),
      ),
      children: [
        for (final budget in store.budgets)
          Builder(
            builder: (context) {
              final category = store.categoryById(budget.categoryId);
              final spent = store.spentForCategoryThisMonth(budget.categoryId);
              final percent = budget.amountMinor == 0
                  ? 0.0
                  : spent / budget.amountMinor;
              return CardShell(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PanelHeader(
                      title: category.name,
                      trailing: '${(percent * 100).round()}%',
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: percent.clamp(0, 1),
                      color: percent > 1
                          ? rose
                          : percent > .85
                          ? amber
                          : emerald,
                      backgroundColor: paperMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatMoney(spent, budget.currency)} / ${formatMoney(budget.amountMinor, budget.currency)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await confirmDestructive(
                            context,
                            'Delete budget?',
                            'This removes the monthly cap after sync.',
                          )) {
                            store.removeBudget(budget.id);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class BudgetEditorSheet extends StatefulWidget {
  const BudgetEditorSheet({super.key, required this.store});
  final BurnrateStore store;

  @override
  State<BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<BudgetEditorSheet> {
  late String _categoryId = widget.store.categories.first.id;
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: 'Add budget',
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.store.categories
                .where((category) => category.nature != CategoryNature.income)
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _categoryId = value ?? _categoryId),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Monthly cap'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim()) ?? 0;
    widget.store.saveBudget(
      categoryId: _categoryId,
      amountMinor: (amount * 100).round(),
    );
    Navigator.pop(context);
  }
}

class PlanningListScreen extends StatelessWidget {
  const PlanningListScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.addLabel,
    required this.onAdd,
    required this.children,
  });

  final String title;
  final String subtitle;
  final String addLabel;
  final VoidCallback onAdd;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: title,
      subtitle: subtitle,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(addLabel),
          ),
          const SizedBox(height: 12),
          if (children.isEmpty)
            EmptyStateCard(
              icon: Icons.inbox_outlined,
              title: 'Nothing here yet',
              body: 'Use ${addLabel.toLowerCase()} to create the first item.',
            )
          else
            for (final child in children) ...[
              child,
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class RecurringRulesScreen extends StatelessWidget {
  const RecurringRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return PlanningListScreen(
      title: 'Recurring',
      subtitle: 'Scheduled income and bills.',
      addLabel: 'Add rule',
      onAdd: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: paper,
        builder: (_) => RecurringRuleEditorSheet(store: store),
      ),
      children: [
        for (final rule in store.recurringRules)
          CardShell(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: paper,
                builder: (_) =>
                    RecurringRuleEditorSheet(store: store, rule: rule),
              ),
              leading: Icon(
                rule.kind == TransactionKind.income
                    ? Icons.trending_up
                    : Icons.autorenew,
              ),
              title: Text(rule.label),
              subtitle: Text(
                '${rule.cadence} · ${store.accountById(rule.accountId).name}',
              ),
              trailing: Wrap(
                children: [
                  Switch(
                    value: !rule.paused,
                    onChanged: (_) => store.toggleRecurringRule(rule.id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirmDestructive(
                        context,
                        'Delete recurring rule?',
                        'This removes the schedule after sync.',
                      )) {
                        store.removeRecurringRule(rule.id);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return PlanningListScreen(
      title: 'Goals',
      subtitle: 'Savings targets and progress.',
      addLabel: 'Add goal',
      onAdd: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: paper,
        builder: (_) => SimpleMoneyEditorSheet(
          title: 'Add goal',
          labelHint: 'Goal label',
          amountHint: 'Target amount',
          onSave: (label, amount) =>
              store.saveGoal(label: label, targetMinor: amount, savedMinor: 0),
        ),
      ),
      children: [
        for (final goal in store.goals)
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PanelHeader(
                  title: goal.label,
                  trailing: shortDate(goal.targetDate),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (goal.savedMinor / goal.targetMinor).clamp(0, 1),
                  color: emerald,
                  backgroundColor: paperMuted,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${formatMoney(goal.savedMinor, goal.currency)} / ${formatMoney(goal.targetMinor, goal.currency)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.savings_outlined),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: paper,
                        builder: (_) => SimpleMoneyEditorSheet(
                          title: 'Update progress',
                          labelHint: 'Goal label',
                          amountHint: 'Saved amount',
                          initialLabel: goal.label,
                          initialAmountMinor: goal.savedMinor,
                          onSave: (label, amount) => store.saveGoal(
                            id: goal.id,
                            label: label,
                            targetMinor: goal.targetMinor,
                            savedMinor: amount,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirmDestructive(
                          context,
                          'Delete goal?',
                          'This removes the savings goal after sync.',
                        )) {
                          store.removeGoal(goal.id);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return PlanningListScreen(
      title: 'Subscriptions',
      subtitle: 'Renewals and cancellation candidates.',
      addLabel: 'Add subscription',
      onAdd: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: paper,
        builder: (_) => SubscriptionEditorSheet(store: store),
      ),
      children: [
        for (final sub in store.subscriptions)
          CardShell(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: paper,
                builder: (_) =>
                    SubscriptionEditorSheet(store: store, subscription: sub),
              ),
              leading: const Icon(Icons.subscriptions_outlined),
              title: Text(sub.service),
              subtitle: Text(
                'Renews ${shortDate(sub.nextRenewalAt)} · ${sub.cadence}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatMoney(sub.amountMinor, store.currency)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirmDestructive(
                        context,
                        'Delete subscription?',
                        'This removes the subscription after sync.',
                      )) {
                        store.removeSubscription(sub.id);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class RecurringRuleEditorSheet extends StatefulWidget {
  const RecurringRuleEditorSheet({super.key, required this.store, this.rule});

  final BurnrateStore store;
  final RecurringRule? rule;

  @override
  State<RecurringRuleEditorSheet> createState() =>
      _RecurringRuleEditorSheetState();
}

class _RecurringRuleEditorSheetState extends State<RecurringRuleEditorSheet> {
  late final _label = TextEditingController(text: widget.rule?.label ?? '');
  late final _amount = TextEditingController(
    text: widget.rule == null
        ? ''
        : (widget.rule!.amountMinor / 100).toStringAsFixed(0),
  );
  late String _accountId =
      widget.rule?.accountId ?? widget.store.accounts.first.id;
  late String _categoryId =
      widget.rule?.categoryId ?? widget.store.categories.first.id;
  late String _cadence = widget.rule?.cadence ?? 'monthly';
  late TransactionKind _kind = widget.rule?.kind ?? TransactionKind.expense;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.rule == null ? 'Add recurring rule' : 'Edit recurring rule',
      child: Column(
        children: [
          TextField(
            controller: _label,
            decoration: InputDecoration(labelText: 'Label', errorText: _error),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TransactionKind>(
            initialValue: _kind,
            decoration: const InputDecoration(labelText: 'Type'),
            items: TransactionKind.values
                .where((kind) => kind != TransactionKind.transfer)
                .map(
                  (kind) => DropdownMenuItem(
                    value: kind,
                    child: Text(kindLabel(kind)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _kind = value ?? _kind),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _cadence,
            decoration: const InputDecoration(labelText: 'Cadence'),
            items: const ['daily', 'weekly', 'monthly', 'yearly']
                .map(
                  (cadence) =>
                      DropdownMenuItem(value: cadence, child: Text(cadence)),
                )
                .toList(),
            onChanged: (value) => setState(() => _cadence = value ?? _cadence),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _accountId,
            decoration: const InputDecoration(labelText: 'Account'),
            items: widget.store.accounts
                .map(
                  (account) => DropdownMenuItem(
                    value: account.id,
                    child: Text(account.name),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _accountId = value ?? _accountId),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.store.categories
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _categoryId = value ?? _categoryId),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    if (_label.text.trim().isEmpty || amount == null || amount <= 0) {
      setState(() => _error = 'Enter a label and positive amount.');
      return;
    }
    widget.store.saveRecurringRule(
      id: widget.rule?.id,
      label: _label.text.trim(),
      amountMinor: (amount * 100).round(),
      accountId: _accountId,
      categoryId: _categoryId,
      cadence: _cadence,
      kind: _kind,
    );
    Navigator.pop(context);
  }
}

class SubscriptionEditorSheet extends StatefulWidget {
  const SubscriptionEditorSheet({
    super.key,
    required this.store,
    this.subscription,
  });

  final BurnrateStore store;
  final SubscriptionItem? subscription;

  @override
  State<SubscriptionEditorSheet> createState() =>
      _SubscriptionEditorSheetState();
}

class _SubscriptionEditorSheetState extends State<SubscriptionEditorSheet> {
  late final _service = TextEditingController(
    text: widget.subscription?.service ?? '',
  );
  late final _amount = TextEditingController(
    text: widget.subscription == null
        ? ''
        : (widget.subscription!.amountMinor / 100).toStringAsFixed(0),
  );
  late String _accountId =
      widget.subscription?.accountId ?? widget.store.accounts.first.id;
  late String _categoryId =
      widget.subscription?.categoryId ?? widget.store.categories.first.id;
  late String _cadence = widget.subscription?.cadence ?? 'monthly';
  String? _error;

  @override
  void dispose() {
    _service.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.subscription == null
          ? 'Add subscription'
          : 'Edit subscription',
      child: Column(
        children: [
          TextField(
            controller: _service,
            decoration: InputDecoration(
              labelText: 'Service',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _cadence,
            decoration: const InputDecoration(labelText: 'Cadence'),
            items: const ['monthly', 'yearly']
                .map(
                  (cadence) =>
                      DropdownMenuItem(value: cadence, child: Text(cadence)),
                )
                .toList(),
            onChanged: (value) => setState(() => _cadence = value ?? _cadence),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _accountId,
            decoration: const InputDecoration(labelText: 'Account'),
            items: widget.store.accounts
                .map(
                  (account) => DropdownMenuItem(
                    value: account.id,
                    child: Text(account.name),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _accountId = value ?? _accountId),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.store.categories
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _categoryId = value ?? _categoryId),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    if (_service.text.trim().isEmpty || amount == null || amount <= 0) {
      setState(() => _error = 'Enter a service and positive amount.');
      return;
    }
    widget.store.saveSubscription(
      id: widget.subscription?.id,
      service: _service.text.trim(),
      amountMinor: (amount * 100).round(),
      accountId: _accountId,
      categoryId: _categoryId,
      cadence: _cadence,
    );
    Navigator.pop(context);
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return AppPage(
      title: 'Settings',
      subtitle: 'Currency, sync, theme, and account session.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          CardShell(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Currency'),
                  subtitle: Text(store.currency),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('Backend'),
                  subtitle: Text(
                    store.baseUrl.isEmpty ? 'Not connected' : store.baseUrl,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: store.canSync ? store.syncFromServer : null,
                  ),
                ),
                SegmentedButton<ThemeMode>(
                  selected: {store.themeMode},
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  onSelectionChanged: (value) =>
                      store.setThemeMode(value.first),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: store.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SimpleMoneyEditorSheet extends StatefulWidget {
  const SimpleMoneyEditorSheet({
    super.key,
    required this.title,
    required this.labelHint,
    required this.amountHint,
    required this.onSave,
    this.initialLabel,
    this.initialAmountMinor,
  });

  final String title;
  final String labelHint;
  final String amountHint;
  final void Function(String label, int amountMinor) onSave;
  final String? initialLabel;
  final int? initialAmountMinor;

  @override
  State<SimpleMoneyEditorSheet> createState() => _SimpleMoneyEditorSheetState();
}

class _SimpleMoneyEditorSheetState extends State<SimpleMoneyEditorSheet> {
  late final _label = TextEditingController(text: widget.initialLabel ?? '');
  late final _amount = TextEditingController(
    text: widget.initialAmountMinor == null
        ? ''
        : (widget.initialAmountMinor! / 100).toStringAsFixed(0),
  );

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.title,
      child: Column(
        children: [
          TextField(
            controller: _label,
            decoration: InputDecoration(labelText: widget.labelHint),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: widget.amountHint),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                final amount = double.tryParse(_amount.text.trim()) ?? 0;
                widget.onSave(
                  _label.text.trim().isEmpty
                      ? widget.labelHint
                      : _label.text.trim(),
                  (amount * 100).round(),
                );
                Navigator.pop(context);
              },
              icon: const Icon(Icons.check),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }
}
