import 'package:equatable/equatable.dart';

class TransactionEntity extends Equatable {
  final int id;
  final DateTime date;
  final int companyId;
  final int accountId;
  final String type;
  final double amount;
  final int currencyId;
  final String description;
  final int categoryId;
  final String note;
  final bool isDeleted;

  const TransactionEntity({
    required this.id,
    required this.date,
    required this.companyId,
    required this.accountId,
    required this.type,
    required this.amount,
    required this.currencyId,
    required this.description,
    this.categoryId = 0,
    this.note = '',
    this.isDeleted = false,
  });

  @override
  List<Object?> get props =>
      [id, date, companyId, accountId, type, amount, currencyId, description, categoryId, note, isDeleted];

  TransactionEntity copyWith({
    int? id,
    DateTime? date,
    int? companyId,
    int? accountId,
    String? type,
    double? amount,
    int? currencyId,
    String? description,
    int? categoryId,
    String? note,
    bool? isDeleted,
  }) =>
      TransactionEntity(
        id: id ?? this.id,
        date: date ?? this.date,
        companyId: companyId ?? this.companyId,
        accountId: accountId ?? this.accountId,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        currencyId: currencyId ?? this.currencyId,
        description: description ?? this.description,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
        isDeleted: isDeleted ?? this.isDeleted,
      );
}
