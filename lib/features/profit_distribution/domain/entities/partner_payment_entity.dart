// Tracks one partner's payment within a distribution
class PartnerPaymentEntity {
  final int id;
  final int distributionId;
  final int partnerId;
  final double sharePercentage; // snapshot at distribution time
  final double calculatedAmount; // totalNetProfit * sharePercentage / 100
  final double cashPaid;
  final double loanRepayment; // auto-creates سداد entry in loans
  final int accountId; // account debited for cash payment (audit trail)
  final int currencyId; // currency of the payment (audit trail)
  final bool isPaid;
  final DateTime? paidDate;
  final String note;
  final bool isDeleted;

  const PartnerPaymentEntity({
    required this.id,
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

  double get totalPaid => cashPaid + loanRepayment;
  double get remaining => calculatedAmount - totalPaid;
}
