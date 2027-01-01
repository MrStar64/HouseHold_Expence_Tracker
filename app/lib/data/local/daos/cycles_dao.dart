import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/cycles_table.dart';

part 'cycles_dao.g.dart';

@DriftAccessor(tables: [Cycles])
class CyclesDao extends DatabaseAccessor<AppDatabase> with _$CyclesDaoMixin {
  CyclesDao(super.db);

  Stream<Cycle?> watchActiveCycle() {
    return (select(cycles)
          ..where((t) => t.status.equals('active') & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.startDate)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<Cycle?> getActiveCycle() {
    return (select(cycles)
          ..where((t) => t.status.equals('active') & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.startDate)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<List<Cycle>> watchPastCycles() {
    return (select(cycles)
          ..where((t) => t.status.equals('closed') & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.startDate)]))
        .watch();
  }

  Future<List<Cycle>> getAllNonDeletedCycles() {
    return (select(cycles)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.startDate)]))
        .get();
  }

  Future<Cycle?> getById(String id) {
    return (select(cycles)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Cycle>> getPendingCycles() {
    return (select(cycles)..where((t) => t.syncStatus.isNotValue('synced')))
        .get();
  }

  Stream<int> watchPendingCount() {
    final countExp = cycles.id.count();
    final query = selectOnly(cycles)
      ..addColumns([countExp])
      ..where(cycles.syncStatus.isNotValue('synced'));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Future<void> upsertCycle(CyclesCompanion entry) async {
    await into(cycles).insertOnConflictUpdate(entry);
  }

  Future<void> markSynced(String id, DateTime expectedUpdatedAt) async {
    await (update(cycles)
          ..where(
            (t) => t.id.equals(id) & t.updatedAt.equals(expectedUpdatedAt),
          ))
        .write(const CyclesCompanion(syncStatus: Value('synced')));
  }
}
