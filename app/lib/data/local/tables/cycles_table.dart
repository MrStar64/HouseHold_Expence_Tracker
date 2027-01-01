import 'package:drift/drift.dart';

class Cycles extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  RealColumn get amountReceived => real()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get status => text()(); // 'active' | 'closed'
  TextColumn get rolledOverFrom => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}
