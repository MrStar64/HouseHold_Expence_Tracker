// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cycles_dao.dart';

// ignore_for_file: type=lint
mixin _$CyclesDaoMixin on DatabaseAccessor<AppDatabase> {
  $CyclesTable get cycles => attachedDatabase.cycles;
  CyclesDaoManager get managers => CyclesDaoManager(this);
}

class CyclesDaoManager {
  final _$CyclesDaoMixin _db;
  CyclesDaoManager(this._db);
  $$CyclesTableTableManager get cycles =>
      $$CyclesTableTableManager(_db.attachedDatabase, _db.cycles);
}
