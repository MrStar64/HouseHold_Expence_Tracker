import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

class ExpenseRepository {
  ExpenseRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Expense>> watchExpensesForCycle(String cycleId) =>
      _db.expensesDao.watchExpensesForCycle(cycleId);

  Stream<List<Expense>> watchAllExpenses() =>
      _db.expensesDao.watchAllExpenses();

  Stream<double> watchTotalSpentForCycle(String cycleId) =>
      _db.expensesDao.watchTotalSpentForCycle(cycleId);

  Future<void> addExpense({
    required String cycleId,
    required String itemName,
    required double amount,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final now = DateTime.now().toUtc();
    final trimmedNote = note?.trim();
    await _db.expensesDao.upsertExpense(
      ExpensesCompanion.insert(
        id: _uuid.v4(),
        cycleId: cycleId,
        itemName: itemName.trim(),
        amount: amount,
        category: category,
        date: date.toUtc(),
        note: Value(
          trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        ),
        updatedAt: now,
        isDeleted: const Value(false),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> updateExpense({
    required Expense existing,
    required String itemName,
    required double amount,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final now = DateTime.now().toUtc();
    final trimmedNote = note?.trim();
    await _db.expensesDao.upsertExpense(
      ExpensesCompanion(
        id: Value(existing.id),
        cycleId: Value(existing.cycleId),
        itemName: Value(itemName.trim()),
        amount: Value(amount),
        category: Value(category),
        date: Value(date.toUtc()),
        note: Value(
          trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        ),
        updatedAt: Value(now),
        isDeleted: Value(existing.isDeleted),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> softDeleteExpense(Expense existing) async {
    final now = DateTime.now().toUtc();
    await _db.expensesDao.upsertExpense(
      ExpensesCompanion(
        id: Value(existing.id),
        cycleId: Value(existing.cycleId),
        itemName: Value(existing.itemName),
        amount: Value(existing.amount),
        category: Value(existing.category),
        date: Value(existing.date),
        note: Value(existing.note),
        updatedAt: Value(now),
        isDeleted: const Value(true),
        syncStatus: const Value('pending'),
      ),
    );
  }
}
