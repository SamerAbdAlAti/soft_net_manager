import 'package:equatable/equatable.dart';

class TransferEntity extends Equatable {
  final int id;
  final DateTime dateTime;
  final int fromCompanyId;
  final double amount;
  final int currencyId;
  final int accountId;
  final String description;
  final String purpose;
  final String notes;
  final String status;
  final String imageFilePath;
  final bool isDeleted;

  const TransferEntity({
    required this.id,
    required this.dateTime,
    required this.fromCompanyId,
    required this.amount,
    required this.currencyId,
    required this.accountId,
    required this.description,
    this.purpose = '',
    this.notes = '',
    this.status = 'لم يتم التحويل',
    this.imageFilePath = '',
    this.isDeleted = false,
  });

  bool get isConfirmed => status == 'تم التحويل';

  @override
  List<Object?> get props => [
        id, dateTime, fromCompanyId, amount, currencyId, accountId,
        description, purpose, notes, status, imageFilePath, isDeleted
      ];

  TransferEntity copyWith({
    int? id,
    DateTime? dateTime,
    int? fromCompanyId,
    double? amount,
    int? currencyId,
    int? accountId,
    String? description,
    String? purpose,
    String? notes,
    String? status,
    String? imageFilePath,
    bool? isDeleted,
  }) =>
      TransferEntity(
        id: id ?? this.id,
        dateTime: dateTime ?? this.dateTime,
        fromCompanyId: fromCompanyId ?? this.fromCompanyId,
        amount: amount ?? this.amount,
        currencyId: currencyId ?? this.currencyId,
        accountId: accountId ?? this.accountId,
        description: description ?? this.description,
        purpose: purpose ?? this.purpose,
        notes: notes ?? this.notes,
        status: status ?? this.status,
        imageFilePath: imageFilePath ?? this.imageFilePath,
        isDeleted: isDeleted ?? this.isDeleted,
      );
}
