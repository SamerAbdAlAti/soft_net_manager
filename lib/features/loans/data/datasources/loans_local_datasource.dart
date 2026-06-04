import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/loan_entry_ob.dart';
import '../models/partner_ob.dart';

class LoansLocalDatasource {
  final ObjectBoxStore _store;
  late final Box<PartnerOb> _partners;
  late final Box<LoanEntryOb> _entries;

  LoansLocalDatasource(this._store) {
    _partners = _store.box<PartnerOb>();
    _entries = _store.box<LoanEntryOb>();
  }

  // ── Partners ────────────────────────────────────────────────────────────────

  List<PartnerOb> getPartners({bool activeOnly = false}) {
    Condition<PartnerOb> cond = PartnerOb_.isDeleted.equals(false);
    if (activeOnly) cond = cond & PartnerOb_.isActive.equals(true);
    return _partners.query(cond).order(PartnerOb_.name).build().find();
  }

  int putPartner(PartnerOb p) => _partners.put(p);
  PartnerOb? getPartner(int id) => _partners.get(id);

  // ── Loan entries ────────────────────────────────────────────────────────────

  List<LoanEntryOb> getLoanEntries({
    DateTime? from,
    DateTime? to,
    int? partnerId,
    int? companyId,
    String? searchText,
  }) {
    Condition<LoanEntryOb> cond = LoanEntryOb_.isDeleted.equals(false);

    if (from != null) cond = cond & LoanEntryOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & LoanEntryOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    if (partnerId != null && partnerId > 0) cond = cond & LoanEntryOb_.partnerId.equals(partnerId);
    if (companyId != null && companyId > 0) cond = cond & LoanEntryOb_.companyId.equals(companyId);

    var results = _entries.query(cond).order(LoanEntryOb_.date, flags: Order.descending).build().find();

    if (searchText != null && searchText.isNotEmpty) {
      final lower = searchText.toLowerCase();
      results = results
          .where((e) =>
              e.description.toLowerCase().contains(lower) ||
              e.note.toLowerCase().contains(lower))
          .toList();
    }

    return results;
  }

  int putLoanEntry(LoanEntryOb e) => _entries.put(e);
  LoanEntryOb? getLoanEntry(int id) => _entries.get(id);

  /// Sum of all سداد entries — partner entries only, optional date range
  double getTotalRepayments({DateTime? from, DateTime? to}) {
    Condition<LoanEntryOb> cond = LoanEntryOb_.isDeleted.equals(false) &
        LoanEntryOb_.entryType.equals('سداد');
    if (from != null) cond = cond & LoanEntryOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to   != null) cond = cond & LoanEntryOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    final entries = _entries.query(cond).build().find()
        .where((e) => e.partnerId > 0); // partner entries only
    return entries.fold(0.0, (s, e) => s + e.amount);
  }

  /// Sum of (all سلفة - all سداد) for all partners (partner entries only, all time)
  double getTotalOutstandingBalance() {
    final all = _entries
        .query(LoanEntryOb_.isDeleted.equals(false))
        .build()
        .find()
        .where((e) => e.partnerId > 0) // partner entries only
        .toList();
    final loaned = all.where((e) => e.entryType == 'سلفة').fold(0.0, (s, e) => s + e.amount);
    final repaid = all.where((e) => e.entryType == 'سداد').fold(0.0, (s, e) => s + e.amount);
    return loaned - repaid;
  }

  double getPartnerLoanBalance(int partnerId) {
    final cond = LoanEntryOb_.isDeleted.equals(false) &
        LoanEntryOb_.partnerId.equals(partnerId);
    final all = _entries.query(cond).build().find();
    final loaned = all.where((e) => e.entryType == 'سلفة').fold(0.0, (s, e) => s + e.amount);
    final repaid = all.where((e) => e.entryType == 'سداد').fold(0.0, (s, e) => s + e.amount);
    return loaned - repaid;
  }
}
