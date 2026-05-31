import 'package:objectbox/objectbox.dart';

@Entity()
class TransactionOb {
  @Id()
  int id;

  @Property(type: PropertyType.date)
  DateTime date;

  int companyId;
  int accountId;
  String type; // 'دخل' | 'مصروف'
  double amount;
  int currencyId;
  String description;
  int categoryId;
  String note;
  bool isDeleted;

  TransactionOb({
    this.id = 0,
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
}
