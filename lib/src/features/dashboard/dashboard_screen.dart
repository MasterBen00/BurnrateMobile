import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final runwayColor = store.runwayDays < 14
        ? rose
        : store.runwayDays < 30
        ? amber
        : emerald;

    return AppPage(
      title: 'Dashboard',
      subtitle: 'Burn, runway, where the money is going.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          SyncStatusBanner(store: store),
          const SizedBox(height: 12),
          if (store.isSyncing && !store.hasServerData) ...[
            const LoadingListSkeleton(rows: 3),
            const SizedBox(height: 12),
          ],
          CardShell(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionKicker('RUNWAY'),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${store.runwayDays}',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineLarge?.copyWith(fontSize: 58),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 9),
                      child: Text(
                        'days',
                        style: TextStyle(
                          color: mutedInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    StatusPill(
                      label: store.runwayDays < 14
                          ? 'Tight'
                          : store.runwayDays < 30
                          ? 'Watch'
                          : 'Steady',
                      color: runwayColor,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (store.runwayDays / 90).clamp(0, 1),
                    minHeight: 10,
                    color: runwayColor,
                    backgroundColor: paperMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${formatMoney(store.runwayBalanceMinor, store.currency)} liquid balance at ${formatMoney(store.dailyBurnMinor, store.currency)} per day.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MetricsGrid(store: store),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(title: 'Cashflow', trailing: '14 days'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: CashflowChart(points: store.cashflow),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(title: 'Categories', trailing: 'Month'),
                const SizedBox(height: 10),
                for (final row in store.categorySpend.take(5)) ...[
                  CategorySpendRow(row: row, currency: store.currency),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(title: 'Recent activity', trailing: 'Latest'),
                const SizedBox(height: 6),
                for (final transaction in store.transactions.take(5))
                  TransactionTile(transaction: transaction, compact: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MetricsGrid extends StatelessWidget {
  const MetricsGrid({super.key, required this.store});

  final BurnrateStore store;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.42,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: [
        MetricCard(
          label: 'Daily burn',
          value: formatMoney(store.dailyBurnMinor, store.currency),
          icon: Icons.local_fire_department_outlined,
          color: rose,
        ),
        MetricCard(
          label: 'Monthly burn',
          value: formatMoney(store.monthExpenseMinor, store.currency),
          icon: Icons.trending_down,
          color: amber,
        ),
        MetricCard(
          label: 'Savings rate',
          value: '${(store.savingsRate * 100).round()}%',
          icon: Icons.savings_outlined,
          color: emerald,
        ),
        MetricCard(
          label: 'Recurring',
          value: '${(store.recurringRatio * 100).round()}%',
          icon: Icons.autorenew,
          color: violet,
        ),
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CardShell(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const Spacer(),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 3),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
