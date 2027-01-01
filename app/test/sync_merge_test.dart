import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:household_expense_tracker/data/local/app_database.dart';
import 'package:household_expense_tracker/data/remote/sync_api_client.dart';
import 'package:household_expense_tracker/data/remote/sync_dtos.dart';
import 'package:household_expense_tracker/data/repositories/sync_repository.dart';

class _FakeSyncApiClient extends SyncApiClient {
  _FakeSyncApiClient(this.pullResponse);

  final SyncPullResponseDto pullResponse;

  @override
  Future<SyncPushResponseDto> push({
    required String baseUrl,
    required List<CycleDto> cycles,
    required List<ExpenseDto> expenses,
  }) async {
    return SyncPushResponseDto(
      acceptedCycleIds: cycles.map((c) => c.id).toList(),
      acceptedExpenseIds: expenses.map((e) => e.id).toList(),
      serverTime: DateTime.utc(2027, 1, 1, 12, 0),
    );
  }

  @override
  Future<SyncPullResponseDto> pull({
    required String baseUrl,
    DateTime? since,
  }) async {
    return pullResponse;
  }
}

void main() {
  test('syncNow pushes pending local records and merges newer remote records',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final localTime = DateTime.utc(2027, 1, 1, 10, 0);
    await db.cyclesDao.upsertCycle(
      CyclesCompanion.insert(
        id: 'c1',
        title: 'Local Cycle',
        amountReceived: 5000,
        startDate: localTime,
        status: 'active',
        updatedAt: localTime,
        syncStatus: const Value('pending'),
      ),
    );

    final remoteTime = DateTime.utc(2027, 1, 1, 11, 0);
    final api = _FakeSyncApiClient(
      SyncPullResponseDto(
        cycles: [
          CycleDto(
            id: 'c1',
            title: 'Remote Updated Cycle',
            amountReceived: 5000,
            startDate: localTime,
            status: 'active',
            updatedAt: remoteTime,
            isDeleted: false,
          ),
        ],
        expenses: const [],
        serverTime: remoteTime,
      ),
    );

    final repo = SyncRepository(db, api);
    final serverTime = await repo.syncNow(
      baseUrl: 'http://localhost:8000',
      lastSyncedAt: null,
    );

    expect(serverTime, remoteTime);
    final syncedCycle = await db.cyclesDao.getById('c1');
    expect(syncedCycle?.title, 'Remote Updated Cycle');
    expect(syncedCycle?.syncStatus, 'synced');
  });
}
