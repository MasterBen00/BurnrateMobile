import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../features/accounts/accounts_screen.dart';
import '../../features/planning/planning_screens.dart';
import '../../domain/models.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return AppPage(
      title: 'More',
      subtitle: 'Setup, exports, and the calm admin corners.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PanelHeader(
                  title: 'Backend sync',
                  trailing: store.hasServerData ? 'Connected' : 'Setup',
                ),
                const SizedBox(height: 10),
                Text(
                  store.baseUrl.isEmpty
                      ? 'Connect this app to the same Next.js Burnrate backend used by the web app.'
                      : store.baseUrl,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (store.syncError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    store.syncError!,
                    style: const TextStyle(color: rose, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: paper,
                          builder: (context) =>
                              BackendSettingsSheet(store: store),
                        ),
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Advanced'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: 'Sync now',
                      onPressed: store.canSync && !store.isSyncing
                          ? store.syncFromServer
                          : null,
                      icon: store.isSyncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: 'Sign out',
                      onPressed: store.signOut,
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              children: [
                FeatureButton(
                  icon: Icons.sync_problem_outlined,
                  label: 'Outbox and conflicts (${store.outboxCount})',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ConflictResolutionScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                FeatureButton(
                  icon: Icons.sell_outlined,
                  label: 'Tags',
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const TagsScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(title: 'Categories', trailing: 'Seeded'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in store.categories)
                      Chip(
                        avatar: Icon(
                          category.icon,
                          size: 18,
                          color: category.color,
                        ),
                        label: Text(category.name),
                        backgroundColor: paperMuted,
                        side: const BorderSide(color: border),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(
                  title: 'AI-ready export',
                  trailing: 'Markdown',
                ),
                const SizedBox(height: 10),
                Text(
                  'The mobile app can already compose the same kind of structured summary Burnrate is built around.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: paper,
                      builder: (context) => ExportSheet(store: store),
                    ),
                    icon: const Icon(Icons.ios_share_outlined),
                    label: const Text('Preview export'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const CardShell(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.cloud_off_outlined),
              title: Text('Offline-first shell'),
              subtitle: Text(
                'Backend sync can plug in behind this local model.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BackendSettingsSheet extends StatefulWidget {
  const BackendSettingsSheet({super.key, required this.store});

  final BurnrateStore store;

  @override
  State<BackendSettingsSheet> createState() => _BackendSettingsSheetState();
}

class _BackendSettingsSheetState extends State<BackendSettingsSheet> {
  late final TextEditingController _urlController;
  late final TextEditingController _tokenController;
  late final TextEditingController _cookieController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.store.baseUrl);
    _tokenController = TextEditingController(text: widget.store.bearerToken);
    _cookieController = TextEditingController(text: widget.store.cookieHeader);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    _cookieController.dispose();
    super.dispose();
  }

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
            const SizedBox(height: 18),
            Text('Backend sync', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Manual session setup for debugging. Normal mobile sign-in uses the email-code screen.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Backend URL',
                hintText: 'http://127.0.0.1:3000',
                prefixIcon: Icon(Icons.link),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tokenController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Bearer session token',
                hintText: 'Paste token from /api/mobile/auth/session-token',
                prefixIcon: Icon(Icons.vpn_key_outlined),
              ),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: const Text('Advanced cookie fallback'),
              subtitle: const Text(
                'Only needed for browser-only local testing.',
              ),
              children: [
                TextField(
                  controller: _cookieController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Cookie header',
                    hintText: 'better-auth.session_token=...',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_sync_outlined),
                label: const Text('Save and sync'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.store.saveBackendSettings(
      serverUrl: _urlController.text,
      token: _tokenController.text,
      cookie: _cookieController.text,
    );
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }
}

class ConflictResolutionScreen extends StatelessWidget {
  const ConflictResolutionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final rows = store.pendingOutbox;
    return AppPage(
      title: 'Outbox',
      subtitle: 'Queued offline changes and conflicts.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (rows.isEmpty)
            const EmptyStateCard(
              icon: Icons.cloud_done_outlined,
              title: 'Nothing queued',
              body: 'Offline changes will appear here until they sync.',
            )
          else
            for (final operation in rows) ...[
              CardShell(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PanelHeader(
                      title: operation.label ?? operation.entityType,
                      trailing: operation.conflict
                          ? 'Conflict'
                          : operation.method,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${operation.entityType} ${operation.entityId}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    if (operation.conflict)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                store.keepMobileConflict(operation.id),
                            child: const Text('Keep mobile'),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                store.keepServerConflict(operation.id),
                            child: const Text('Keep web'),
                          ),
                          OutlinedButton(
                            onPressed: operation.entityType == 'transaction'
                                ? () =>
                                      store.duplicateConflictAsNew(operation.id)
                                : null,
                            child: const Text('Duplicate'),
                          ),
                          TextButton(
                            onPressed: () =>
                                store.discardQueuedChange(operation.id),
                            child: const Text('Discard'),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => store.syncFromServer(force: true),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                store.discardQueuedChange(operation.id),
                            child: const Text('Discard'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class TagsScreen extends StatelessWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return AppPage(
      title: 'Tags',
      subtitle: 'Labels shared by web and mobile transactions.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          OutlinedButton.icon(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: paper,
              builder: (_) => TagEditorSheet(store: store),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add tag'),
          ),
          const SizedBox(height: 12),
          if (store.tags.isEmpty)
            const EmptyStateCard(
              icon: Icons.sell_outlined,
              title: 'No tags yet',
              body: 'Create tags here and they sync to the web app.',
            )
          else
            for (final tag in store.tags) ...[
              CardShell(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(backgroundColor: tag.color, radius: 10),
                  title: Text(tag.name),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: paper,
                          builder: (_) =>
                              TagEditorSheet(store: store, tag: tag),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await confirmDestructive(
                            context,
                            'Delete tag?',
                            'This removes the tag from mobile and web after sync.',
                          )) {
                            store.removeTag(tag.id);
                          }
                        },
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

class TagEditorSheet extends StatefulWidget {
  const TagEditorSheet({super.key, required this.store, this.tag});

  final BurnrateStore store;
  final Tag? tag;

  @override
  State<TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends State<TagEditorSheet> {
  late final _name = TextEditingController(text: widget.tag?.name ?? '');
  late Color _color = widget.tag?.color ?? blue;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.tag == null ? 'Add tag' : 'Edit tag',
      child: Column(
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: 'Name', errorText: _error),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [blue, emerald, amber, rose, violet]
                .map(
                  (color) => ChoiceChip(
                    selected: _color == color,
                    label: const Text(''),
                    avatar: CircleAvatar(backgroundColor: color, radius: 8),
                    onSelected: (_) => setState(() => _color = color),
                  ),
                )
                .toList(),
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
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a tag name.');
      return;
    }
    widget.store.saveTag(id: widget.tag?.id, name: name, color: _color);
    Navigator.pop(context);
  }
}

class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, required this.store});

  final BurnrateStore store;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  late String _content = widget.store.exportMarkdown();
  String _format = 'markdown';
  bool _loading = false;

  Future<void> _loadServerExport() async {
    setState(() => _loading = true);
    final value = await widget.store.exportFromServer(_format);
    if (!mounted) return;
    setState(() {
      _content = value;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Export preview',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Server export',
                    onPressed: _loading ? null : _loadServerExport,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download_outlined),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                selected: {_format},
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'markdown', label: Text('MD')),
                  ButtonSegment(value: 'json', label: Text('JSON')),
                  ButtonSegment(value: 'csv', label: Text('CSV')),
                ],
                onSelectionChanged: (value) =>
                    setState(() => _format = value.first),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: CardShell(
                  child: SingleChildScrollView(
                    controller: controller,
                    child: SelectableText(
                      _content,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
