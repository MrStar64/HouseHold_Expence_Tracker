import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:household_expense_tracker/data/local/app_database.dart';
import 'package:household_expense_tracker/data/repositories/cycle_repository.dart';
import 'package:household_expense_tracker/data/repositories/expense_repository.dart';

void main() {
  late AppDatabase db;
  late CycleRepository cycleRepo;
  late ExpenseRepository expenseRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    cycleRepo = CycleRepository(db);
    expenseRepo = ExpenseRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates cycle and rolls over remaining balance into next cycle',
      () async {
    final first = await cycleRepo.createCycle(
      title: 'Cycle 1',
      amountReceived: 5000,
      startDate: DateTime(2027, 1, 1),
    );

    await expenseRepo.addExpense(
      cycleId: first.id,
      itemName: 'Rice & Dal',
      amount: 1200,
      category: 'Groceries',
      date: DateTime(2027, 1, 2),
    );

    final second = await cycleRepo.createCycle(
      title: 'Cycle 2',
      amountReceived: 3000,
      startDate: DateTime(2027, 1, 10),
      rollOverRemaining: true,
    );

    expect(second.amountReceived, 6800);
    expect(second.rolledOverFrom, first.id);
    expect(second.status, 'active');

    final closedFirst = await db.cyclesDao.getById(first.id);
    expect(closedFirst?.status, 'closed');
    expect(closedFirst?.endDate, isNotNull);
  });
}
