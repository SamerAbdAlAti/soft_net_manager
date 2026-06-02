// entryType: 'سلفة' = loan given to partner | 'سداد' = repayment received
class LoanEntryEntity {
  final int id;
  final int partnerId;
  final int companyId;
  final int currencyId;
  final double amount;
  final DateTime date;
  final String entryType;
  final String description;
  final String note;
  final bool isDeleted;

  const LoanEntryEntity({
    required this.id,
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
