import 'package:objectbox/objectbox.dart';

@Entity()
class LoanEntryOb {
  @Id()
  int id;
  int partnerId;
  int companyId;
  int currencyId;
  double amount;

  @Property(type: PropertyType.date)
  DateTime date;

  String entryType; // 'سلفة' | 'سداد'
  String description;
  String note;
  bool isDeleted;

  LoanEntryOb({
    this.id = 0,
    required this.partnerId,
    required this.companyId,
    required this.currencyId,
    required this.amount,
    required this.date,
    required this.entryType,
    this.description = '',
    this.note = '',
    this.isDeleted = false,
  });
}
