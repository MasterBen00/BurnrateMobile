import 'package:burnrate_mobile_app/src/domain/models.dart';
import 'package:burnrate_mobile_app/src/domain/transaction_search.dart';
import 'package:burnrate_mobile_app/src/app/app.dart';
import 'package:burnrate_mobile_app/src/features/transactions/transactions_screen.dart';
import 'package:burnrate_mobile_app/src/state/burnrate_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('history searches cached notes and clears filters offline', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppScope(
        notifier: BurnrateStore.seeded(),
        child: const MaterialApp(home: Scaffold(body: TransactionsScreen())),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Groceries');
    await tester.pump();
    expect(find.textContaining('Groceries'), findsWidgets);
    expect(find.textContaining('Apartment rent'), findsNothing);
    expect(find.text('Search all online history'), findsNothing);

    await tester.enterText(find.byType(TextField), 'missing-note');
    await tester.pump();
    expect(find.text('No matching cached transactions.'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(find.text('No matching cached transactions.'), findsNothing);
  });

  test('cached history combines note, either account, category and date', () {
    final transaction = MoneyTransaction(
      id: 'old',
      kind: TransactionKind.transfer,
      amountMinor: 500,
      currency: 'BDT',
      accountId: 'bank',
      toAccountId: 'savings',
      categoryId: 'travel',
      occurredAt: DateTime.utc(2020, 1, 31, 23, 59),
      note: 'Train tickets',
    );
    final day = DateTime(2020, 1, 31);
    expect(
      TransactionSearch(
        text: ' TRAIN ',
        accountId: 'savings',
        categoryId: 'travel',
        from: day,
        to: day,
      ).matches(transaction),
      isTrue,
    );
    expect(
      TransactionSearch(to: DateTime(2020, 1, 30)).matches(transaction),
      isFalse,
    );
    expect(const TransactionSearch(text: '%').matches(transaction), isFalse);
  });
}
