class CycleDto {
  const CycleDto({
    required this.id,
    required this.title,
    required this.amountReceived,
    required this.startDate,
    this.endDate,
    required this.status,
    this.rolledOverFrom,
    required this.updatedAt,
    required this.isDeleted,
  });

  final String id;
  final String title;
  final double amountReceived;
  final DateTime startDate;
  final DateTime? endDate;
  final String status;
  final String? rolledOverFrom;
  final DateTime updatedAt;
  final bool isDeleted;

  factory CycleDto.fromJson(Map<String, dynamic> json) {
    return CycleDto(
      id: json['id'] as String,
      title: json['title'] as String,
      amountReceived: (json['amount_received'] as num).toDouble(),
      startDate: DateTime.parse(json['start_date'] as String).toUtc(),
      endDate: json['end_date'] != null
          ? DateTime.parse(json['end_date'] as String).toUtc()
          : null,
      status: json['status'] as String,
      rolledOverFrom: json['rolled_over_from'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      isDeleted: json['is_deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount_received': amountReceived,
        'start_date': startDate.toUtc().toIso8601String(),
        'end_date': endDate?.toUtc().toIso8601String(),
        'status': status,
        'rolled_over_from': rolledOverFrom,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'is_deleted': isDeleted,
      };
}

class ExpenseDto {
  const ExpenseDto({
    required this.id,
    required this.cycleId,
    required this.itemName,
    required this.amount,
    required this.category,
    required this.date,
    this.note,
    required this.updatedAt,
    required this.isDeleted,
  });

  final String id;
  final String cycleId;
  final String itemName;
  final double amount;
  final String category;
  final DateTime date;
  final String? note;
  final DateTime updatedAt;
  final bool isDeleted;

  factory ExpenseDto.fromJson(Map<String, dynamic> json) {
    return ExpenseDto(
      id: json['id'] as String,
      cycleId: json['cycle_id'] as String,
      itemName: json['item_name'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      date: DateTime.parse(json['date'] as String).toUtc(),
      note: json['note'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      isDeleted: json['is_deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cycle_id': cycleId,
        'item_name': itemName,
        'amount': amount,
        'category': category,
        'date': date.toUtc().toIso8601String(),
        'note': note,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'is_deleted': isDeleted,
      };
}

class SyncPushResponseDto {
  const SyncPushResponseDto({
    required this.acceptedCycleIds,
    required this.acceptedExpenseIds,
    required this.serverTime,
  });

  final List<String> acceptedCycleIds;
  final List<String> acceptedExpenseIds;
  final DateTime serverTime;

  factory SyncPushResponseDto.fromJson(Map<String, dynamic> json) {
    return SyncPushResponseDto(
      acceptedCycleIds: List<String>.from(json['accepted_cycle_ids'] as List),
      acceptedExpenseIds:
          List<String>.from(json['accepted_expense_ids'] as List),
      serverTime: DateTime.parse(json['server_time'] as String).toUtc(),
    );
  }
}

class SyncPullResponseDto {
  const SyncPullResponseDto({
    required this.cycles,
    required this.expenses,
    required this.serverTime,
  });

  final List<CycleDto> cycles;
  final List<ExpenseDto> expenses;
  final DateTime serverTime;

  factory SyncPullResponseDto.fromJson(Map<String, dynamic> json) {
    return SyncPullResponseDto(
      cycles: (json['cycles'] as List)
          .map((e) => CycleDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      expenses: (json['expenses'] as List)
          .map((e) => ExpenseDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      serverTime: DateTime.parse(json['server_time'] as String).toUtc(),
    );
  }
}
