import 'package:objectbox/objectbox.dart';

@Entity()
class TransferOb {
  @Id()
  int id;

  @Property(type: PropertyType.date)
  DateTime dateTime;

  int fromCompanyId;
  double amount;
  int currencyId;
  int accountId;
  String description;
  String purpose;
  String notes;
  String status; // 'لم يتم التحويل' | 'تم التحويل'
  String imageFilePath;
  bool isDeleted;

  TransferOb({
    this.id = 0,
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
}
