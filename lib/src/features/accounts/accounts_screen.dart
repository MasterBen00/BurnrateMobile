import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../domain/models.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return AppPage(
      title: 'Accounts',
      subtitle: 'Manage balances, wallets, and runway inclusion.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: paper,
                builder: (context) => AccountEditorSheet(store: store),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add account'),
            ),
          ),
          const SizedBox(height: 12),
          for (final account in store.accounts) ...[
            InkWell(
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: paper,
                builder: (context) =>
                    AccountEditorSheet(store: store, account: account),
              ),
              child: CardShell(
                child: Row(
                  children: [
                    AccountAvatar(type: account.type),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${accountTypeLabel(account.type)} · Burn ${account.includeInBurn ? 'on' : 'off'} · Runway ${account.includeInRunway ? 'on' : 'off'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(
                        store.balanceFor(account.id),
                        account.currency,
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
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

class EditorScaffold extends StatelessWidget {
  const EditorScaffold({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class AccountEditorSheet extends StatefulWidget {
  const AccountEditorSheet({super.key, required this.store, this.account});

  final BurnrateStore store;
  final Account? account;

  @override
  State<AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<AccountEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _opening;
  late AccountType _type;
  late bool _burn;
  late bool _runway;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _name = TextEditingController(text: account?.name ?? '');
    _opening = TextEditingController(
      text: account == null
          ? '0'
          : (account.openingBalanceMinor / 100).toStringAsFixed(0),
    );
    _type = account?.type ?? AccountType.cash;
    _burn = account?.includeInBurn ?? true;
    _runway = account?.includeInRunway ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.account == null ? 'Add account' : 'Edit account',
      child: Column(
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AccountType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Type'),
            items: AccountType.values
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(accountTypeLabel(type)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _type = value ?? _type),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _opening,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Opening balance'),
          ),
          SwitchListTile(
            value: _burn,
            onChanged: (value) => setState(() => _burn = value),
            title: const Text('Include in burn'),
          ),
          SwitchListTile(
            value: _runway,
            onChanged: (value) => setState(() => _runway = value),
            title: const Text('Include in runway'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                ),
              ),
              if (widget.account != null) ...[
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: () async {
                    final txCount = widget.store.transactions
                        .where(
                          (tx) =>
                              tx.accountId == widget.account!.id ||
                              tx.toAccountId == widget.account!.id,
                        )
                        .length;
                    if (await confirmDestructive(
                      context,
                      'Archive account?',
                      'This archives the account after sync. $txCount transaction${txCount == 1 ? '' : 's'} reference it.',
                    )) {
                      widget.store.removeAccount(widget.account!.id);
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
    final opening = double.tryParse(_opening.text.trim()) ?? 0;
    widget.store.saveAccount(
      id: widget.account?.id,
      name: _name.text.trim().isEmpty ? 'Account' : _name.text.trim(),
      type: _type,
      openingBalanceMinor: (opening * 100).round(),
      includeInBurn: _burn,
      includeInRunway: _runway,
    );
    Navigator.pop(context);
  }
}
