import 'package:objectbox/objectbox.dart';

@Entity()
class PartnerPaymentOb {
  @Id()
  int id;

  int distributionId;
  int partnerId;
  double sharePercentage;
  double calculatedAmount;
  double cashPaid;
  double loanRepayment;
  int accountId;
  int currencyId;
  bool isPaid;

  @Property(type: PropertyType.date)
  DateTime? paidDate;

  String note;
  bool isDeleted;

  PartnerPaymentOb({
    this.id = 0,
    required this.distributionId,
    required this.partnerId,
    required this.sharePercentage,
    required this.calculatedAmount,
    this.cashPaid = 0,
    this.loanRepayment = 0,
    this.accountId = 0,
    this.currencyId = 0,
    this.isPaid = false,
    this.paidDate,
    this.note = '',
    this.isDeleted = false,
  });
}
