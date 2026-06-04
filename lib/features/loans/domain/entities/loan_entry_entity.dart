// entryType: 'سلفة' = loan given | 'سداد' = repayment received
// externalName: non-empty when the counterpart is external (not a registered partner)
class LoanEntryEntity {
  final int id;
  final int partnerId;      // 0 when external
  final int companyId;
  final int currencyId;
  final double amount;
  final DateTime date;
  final String entryType;
  final String description;
  final String note;
  final String externalName; // name of external debtor/creditor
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
    this.externalName = '',
    this.isDeleted = false,
  });

  bool get isExternal => externalName.isNotEmpty;
}
