import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../domain/models.dart';
import '../state/burnrate_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionKicker('BURNRATE'),
              const SizedBox(height: 5),
              Row(
                children: [
                  if (Navigator.of(context).canPop()) ...[
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class CardShell extends StatelessWidget {
  const CardShell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paperElevated,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: mutedInk),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class LoadingListSkeleton extends StatelessWidget {
  const LoadingListSkeleton({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        rows,
        (index) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CardShell(
            child: Row(
              children: [
                Container(width: 42, height: 42, color: paperMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 14, width: 140, color: paperMuted),
                      const SizedBox(height: 8),
                      Container(height: 10, width: 220, color: paperMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmDestructive(
  BuildContext context,
  String title,
  String body,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;
}

class SectionKicker extends StatelessWidget {
  const SectionKicker(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.labelSmall);
  }
}

class PanelHeader extends StatelessWidget {
  const PanelHeader({super.key, required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        Text(
          trailing.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key, required this.store});

  final BurnrateStore store;

  @override
  Widget build(BuildContext context) {
    final hasConflicts = store.conflictTransactionIds.isNotEmpty;
    final color = hasConflicts || store.syncError != null
        ? rose
        : store.outboxCount > 0
        ? amber
        : store.hasServerData
        ? emerald
        : amber;
    final title = store.isSyncing
        ? 'Syncing with Burnrate'
        : hasConflicts
        ? 'Review possible conflicts'
        : store.syncError != null
        ? 'Sync needs attention'
        : store.outboxCount > 0
        ? '${store.outboxCount} queued change${store.outboxCount == 1 ? '' : 's'}'
        : store.hasServerData
        ? 'Synced with web app'
        : 'Local fallback mode';
    final retryText = store.nextRetryAt == null
        ? null
        : 'Retry after ${shortTime(store.nextRetryAt!)}';
    final body =
        (hasConflicts
            ? 'A local pending transaction looks changed or duplicated on web. Open Transactions before retrying.'
            : null) ??
        store.syncError ??
        retryText ??
        (store.hasServerData
            ? 'Last sync ${store.lastSyncAt ?? 'just now'}'
            : 'Open More to connect the same Next.js backend.');

    return CardShell(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(
            store.isSyncing
                ? Icons.sync
                : hasConflicts
                ? Icons.warning_amber_rounded
                : store.hasServerData
                ? Icons.cloud_done_outlined
                : Icons.cloud_off_outlined,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (store.outboxCount > 0) ...[
            const SizedBox(width: 8),
            CountPill(count: store.outboxCount),
          ],
          if (store.canSync)
            IconButton(
              tooltip: 'Sync now',
              onPressed: store.isSyncing
                  ? null
                  : () => store.syncFromServer(force: true),
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    );
  }
}

class CountPill extends StatelessWidget {
  const CountPill({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: amber.withValues(alpha: 0.16),
        border: Border.all(color: amber.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Text(
          '$count',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
        ),
      ),
    );
  }
}

class CategorySpendRow extends StatelessWidget {
  const CategorySpendRow({
    super.key,
    required this.row,
    required this.currency,
  });

  final CategorySpend row;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Icon(row.category.icon, color: row.category.color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                row.category.name,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Text(
              formatMoney(row.amountMinor, currency),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: row.percent.clamp(0, 1),
            minHeight: 7,
            color: row.category.color,
            backgroundColor: paperMuted,
          ),
        ),
      ],
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.compact = false,
    this.onTap,
    this.tagIds,
  });

  final MoneyTransaction transaction;
  final bool compact;
  final VoidCallback? onTap;
  final List<String>? tagIds;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final isTransfer = transaction.kind == TransactionKind.transfer;
    final category = transaction.categoryId == null
        ? null
        : store.categoryById(transaction.categoryId!);
    final color = switch (transaction.kind) {
      TransactionKind.income => emerald,
      TransactionKind.expense => category?.color ?? rose,
      TransactionKind.transfer => blue,
    };
    final account = store.accountById(transaction.accountId);
    final isConflicted = store.conflictTransactionIds.contains(transaction.id);
    final tagNames =
        (tagIds ?? store.transactionTags[transaction.id] ?? const [])
            .map(store.tagById)
            .whereType<Tag>()
            .map((tag) => tag.name)
            .join(', ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 8 : 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Icon(
                isTransfer
                    ? Icons.swap_horiz
                    : category?.icon ?? Icons.payments,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTransfer
                        ? 'Transfer'
                        : category?.name ?? kindLabel(transaction.kind),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      account.name,
                      transaction.note ?? shortDate(transaction.occurredAt),
                      if (tagNames.isNotEmpty) tagNames,
                    ].join(' - '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isConflicted) ...[
              const Icon(Icons.warning_amber_rounded, color: rose, size: 20),
              const SizedBox(width: 6),
            ],
            Text(
              '${transaction.kind == TransactionKind.income
                  ? '+'
                  : transaction.kind == TransactionKind.expense
                  ? '-'
                  : ''}${formatMoney(transaction.amountMinor, transaction.currency)}',
              style: TextStyle(
                color: transaction.kind == TransactionKind.expense
                    ? rose
                    : transaction.kind == TransactionKind.income
                    ? emerald
                    : mutedInk,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.type});

  final AccountType type;

  @override
  Widget build(BuildContext context) {
    final icon = switch (type) {
      AccountType.cash => Icons.payments_outlined,
      AccountType.bank => Icons.account_balance_outlined,
      AccountType.creditCard => Icons.credit_card,
      AccountType.wallet => Icons.phone_android_outlined,
      AccountType.savings => Icons.savings_outlined,
    };
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: paperMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Icon(icon, color: ink),
    );
  }
}

class CashflowChart extends StatelessWidget {
  const CashflowChart({super.key, required this.points});

  final List<CashflowPoint> points;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CashflowPainter(points));
  }
}

class _CashflowPainter extends CustomPainter {
  const _CashflowPainter(this.points);

  final List<CashflowPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = border.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final zeroPaint = Paint()
      ..color = mutedInk.withValues(alpha: 0.45)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.isEmpty) return;
    final maxAbs = points
        .map((point) => point.netMinor.abs())
        .fold<int>(1, math.max)
        .toDouble();
    final zeroY = size.height / 2;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), zeroPaint);

    final barWidth = size.width / (points.length * 1.8);
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = (i + 0.5) * size.width / points.length;
      final magnitude = (point.netMinor.abs() / maxAbs) * (size.height * 0.42);
      final rect = Rect.fromLTWH(
        x - barWidth / 2,
        point.netMinor >= 0 ? zeroY - magnitude : zeroY,
        barWidth,
        math.max(2, magnitude),
      );
      final paint = Paint()
        ..color = point.netMinor >= 0 ? emerald : rose
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CashflowPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
