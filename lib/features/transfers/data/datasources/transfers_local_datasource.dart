import '../../../../core/constants/app_constants.dart';
import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/transfer_ob.dart';

class TransfersLocalDatasource {
  final ObjectBoxStore _store;
  late final Box<TransferOb> _box;

  TransfersLocalDatasource(this._store) {
    _box = _store.box<TransferOb>();
  }

  List<TransferOb> getTransfers({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? status,
    String? searchText,
  }) {
    Condition<TransferOb> cond = TransferOb_.isDeleted.equals(false);

    if (from != null) cond = cond & TransferOb_.dateTime.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & TransferOb_.dateTime.lessOrEqual(to.millisecondsSinceEpoch);
    if (companyId != null && companyId > 0) cond = cond & TransferOb_.fromCompanyId.equals(companyId);
    if (accountId != null && accountId > 0) cond = cond & TransferOb_.accountId.equals(accountId);
    if (status != null && status.isNotEmpty) cond = cond & TransferOb_.status.equals(status);

    var results = _box.query(cond).order(TransferOb_.dateTime).build().find();

    if (searchText != null && searchText.isNotEmpty) {
      final lower = searchText.toLowerCase();
      results = results
          .where((t) =>
              t.description.toLowerCase().contains(lower) ||
              t.purpose.toLowerCase().contains(lower) ||
              t.notes.toLowerCase().contains(lower))
          .toList();
    }

    return results;
  }

  int putTransfer(TransferOb transfer) => _box.put(transfer);
  TransferOb? getTransfer(int id) => _box.get(id);

  double getTotalConfirmed({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? companyId,
  }) {
    Condition<TransferOb> cond = TransferOb_.isDeleted.equals(false) &
        TransferOb_.status.equals(AppConstants.statusConfirmed);

    if (from != null) cond = cond & TransferOb_.dateTime.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & TransferOb_.dateTime.lessOrEqual(to.millisecondsSinceEpoch);
    if (accountId != null && accountId > 0) cond = cond & TransferOb_.accountId.equals(accountId);
    if (companyId != null && companyId > 0) cond = cond & TransferOb_.fromCompanyId.equals(companyId);

    final results = _box.query(cond).build().find();
    return results.fold(0.0, (sum, t) => sum + t.amount);
  }
}
