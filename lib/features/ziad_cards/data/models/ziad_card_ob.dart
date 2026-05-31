import 'package:objectbox/objectbox.dart';

@Entity()
class ZiadCardOb {
  @Id()
  int id;

  @Property(type: PropertyType.date)
  DateTime date;

  int companyId;
  int accountId;
  double amount;
  int currencyId;
  String description;
  String note;
  String invoiceFilePath;
  bool isDeleted;

  ZiadCardOb({
    this.id = 0,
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
}
