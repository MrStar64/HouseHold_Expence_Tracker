import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/cycles_dao.dart';
import 'daos/expenses_dao.dart';
import 'tables/cycles_table.dart';
import 'tables/expenses_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Cycles, Expenses], daos: [CyclesDao, ExpensesDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'household_expense_tracker.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
