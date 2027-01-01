import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

class CycleRepository {
  CycleRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<Cycle?> watchActiveCycle() => _db.cyclesDao.watchActiveCycle();

  Stream<List<Cycle>> watchPastCycles() => _db.cyclesDao.watchPastCycles();

  /// Creates a new active cycle, closing any existing active cycle.
  /// If [rollOverRemaining] is true and a previous active cycle exists,
  /// any positive remaining balance is added to [amountReceived].
  Future<Cycle> createCycle({
    required String title,
    required double amountReceived,
    required DateTime startDate,
    bool rollOverRemaining = false,
  }) async {
    return _db.transaction(() async {
      final now = DateTime.now().toUtc();
      final existing = await _db.cyclesDao.getActiveCycle();
      double finalAmount = amountReceived;
      String? rolledFromId;

      if (existing != null) {
        if (rollOverRemaining) {
          final spent =
              await _db.expensesDao.getTotalSpentForCycle(existing.id);
          final remaining = math.max(0.0, existing.amountReceived - spent);
          finalAmount += remaining;
          rolledFromId = existing.id;
        }

        await _db.cyclesDao.upsertCycle(
          CyclesCompanion(
            id: Value(existing.id),
            title: Value(existing.title),
            amountReceived: Value(existing.amountReceived),
            startDate: Value(existing.startDate),
            endDate: Value(startDate.toUtc()),
            status: const Value('closed'),
            rolledOverFrom: Value(existing.rolledOverFrom),
            updatedAt: Value(now),
            isDeleted: Value(existing.isDeleted),
            syncStatus: const Value('pending'),
          ),
        );
      }

      final newId = _uuid.v4();
      final companion = CyclesCompanion.insert(
        id: newId,
        title: title.trim(),
        amountReceived: finalAmount,
        startDate: startDate.toUtc(),
        endDate: const Value(null),
        status: 'active',
        rolledOverFrom: Value(rolledFromId),
        updatedAt: now,
        isDeleted: const Value(false),
        syncStatus: const Value('pending'),
      );
      await _db.cyclesDao.upsertCycle(companion);
      return (await _db.cyclesDao.getById(newId))!;
    });
  }

  Future<void> closeActiveCycle({DateTime? endDate}) async {
    final active = await _db.cyclesDao.getActiveCycle();
    if (active == null) return;
    final now = DateTime.now().toUtc();
    await _db.cyclesDao.upsertCycle(
      CyclesCompanion(
        id: Value(active.id),
        title: Value(active.title),
        amountReceived: Value(active.amountReceived),
        startDate: Value(active.startDate),
        endDate: Value((endDate ?? now).toUtc()),
        status: const Value('closed'),
        rolledOverFrom: Value(active.rolledOverFrom),
        updatedAt: Value(now),
        isDeleted: Value(active.isDeleted),
        syncStatus: const Value('pending'),
      ),
    );
  }
}
