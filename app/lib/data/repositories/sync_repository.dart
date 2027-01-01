import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../remote/sync_api_client.dart';
import '../remote/sync_dtos.dart';

class SyncRepository {
  SyncRepository(this._db, this._api);

  final AppDatabase _db;
  final SyncApiClient _api;

  Future<bool> testConnection(String baseUrl) => _api.checkHealth(baseUrl);

  /// Executes push then pull using last-write-wins. Returns the server timestamp.
  Future<DateTime> syncNow({
    required String baseUrl,
    required DateTime? lastSyncedAt,
  }) async {
    // 1. Push pending local changes
    final pendingCycles = await _db.cyclesDao.getPendingCycles();
    final pendingExpenses = await _db.expensesDao.getPendingExpenses();

    if (pendingCycles.isNotEmpty || pendingExpenses.isNotEmpty) {
      final pushResp = await _api.push(
        baseUrl: baseUrl,
        cycles: pendingCycles
            .map(
              (c) => CycleDto(
                id: c.id,
                title: c.title,
                amountReceived: c.amountReceived,
                startDate: c.startDate,
                endDate: c.endDate,
                status: c.status,
                rolledOverFrom: c.rolledOverFrom,
                updatedAt: c.updatedAt,
                isDeleted: c.isDeleted,
              ),
            )
            .toList(),
        expenses: pendingExpenses
            .map(
              (e) => ExpenseDto(
                id: e.id,
                cycleId: e.cycleId,
                itemName: e.itemName,
                amount: e.amount,
                category: e.category,
                date: e.date,
                note: e.note,
                updatedAt: e.updatedAt,
                isDeleted: e.isDeleted,
              ),
            )
            .toList(),
      );

      final cycleMap = {for (final c in pendingCycles) c.id: c};
      for (final id in pushResp.acceptedCycleIds) {
        final local = cycleMap[id];
        if (local != null) {
          await _db.cyclesDao.markSynced(local.id, local.updatedAt);
        }
      }

      final expenseMap = {for (final e in pendingExpenses) e.id: e};
      for (final id in pushResp.acceptedExpenseIds) {
        final local = expenseMap[id];
        if (local != null) {
          await _db.expensesDao.markSynced(local.id, local.updatedAt);
        }
      }
    }

    // 2. Pull remote updates since lastSyncedAt
    final pullResp = await _api.pull(baseUrl: baseUrl, since: lastSyncedAt);

    await _db.transaction(() async {
      for (final remote in pullResp.cycles) {
        final local = await _db.cyclesDao.getById(remote.id);
        final shouldApply = local == null ||
            local.syncStatus == 'synced' ||
            remote.updatedAt.isAfter(local.updatedAt.toUtc());
        if (shouldApply) {
          await _db.cyclesDao.upsertCycle(
            CyclesCompanion(
              id: Value(remote.id),
              title: Value(remote.title),
              amountReceived: Value(remote.amountReceived),
              startDate: Value(remote.startDate),
              endDate: Value(remote.endDate),
              status: Value(remote.status),
              rolledOverFrom: Value(remote.rolledOverFrom),
              updatedAt: Value(remote.updatedAt),
              isDeleted: Value(remote.isDeleted),
              syncStatus: const Value('synced'),
            ),
          );
        }
      }

      for (final remote in pullResp.expenses) {
        final local = await _db.expensesDao.getById(remote.id);
        final shouldApply = local == null ||
            local.syncStatus == 'synced' ||
            remote.updatedAt.isAfter(local.updatedAt.toUtc());
        if (shouldApply) {
          await _db.expensesDao.upsertExpense(
            ExpensesCompanion(
              id: Value(remote.id),
              cycleId: Value(remote.cycleId),
              itemName: Value(remote.itemName),
              amount: Value(remote.amount),
              category: Value(remote.category),
              date: Value(remote.date),
              note: Value(remote.note),
              updatedAt: Value(remote.updatedAt),
              isDeleted: Value(remote.isDeleted),
              syncStatus: const Value('synced'),
            ),
          );
        }
      }
    });

    return pullResp.serverTime;
  }
}
