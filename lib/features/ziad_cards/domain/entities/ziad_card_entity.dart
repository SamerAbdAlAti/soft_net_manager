import 'package:equatable/equatable.dart';

class ZiadCardEntity extends Equatable {
  final int id;
  final DateTime date;
  final int companyId;
  final int accountId;
  final double amount;
  final int currencyId;
  final String description;
  final String note;
  final String invoiceFilePath;
  final bool isDeleted;

  const ZiadCardEntity({
    required this.id,
    required this.date,
    required this.companyId,
    required this.accountId,
    required this.amount,
    required this.currencyId,
    required this.description,
    this.note = '',
    this.invoiceFilePath = '',
    this.isDeleted = false,
  });

  @override
  List<Object?> get props => [
        id, date, companyId, accountId, amount, currencyId,
        description, note, invoiceFilePath, isDeleted
      ];

  ZiadCardEntity copyWith({
    int? id,
    DateTime? date,
    int? companyId,
    int? accountId,
    double? amount,
    int? currencyId,
    String? description,
    String? note,
    String? invoiceFilePath,
    bool? isDeleted,
  }) =>
      ZiadCardEntity(
        id: id ?? this.id,
        date: date ?? this.date,
        companyId: companyId ?? this.companyId,
        accountId: accountId ?? this.accountId,
        amount: amount ?? this.amount,
        currencyId: currencyId ?? this.currencyId,
        description: description ?? this.description,
        note: note ?? this.note,
        invoiceFilePath: invoiceFilePath ?? this.invoiceFilePath,
        isDeleted: isDeleted ?? this.isDeleted,
      );
}
