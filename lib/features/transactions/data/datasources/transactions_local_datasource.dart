import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/transaction_ob.dart';

class TransactionsLocalDatasource {
  final ObjectBoxStore _store;
  late final Box<TransactionOb> _box;

  TransactionsLocalDatasource(this._store) {
    _box = _store.box<TransactionOb>();
  }

  List<TransactionOb> getTransactions({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? type,
    int? categoryId,
    String? searchText,
  }) {
    Condition<TransactionOb> cond = TransactionOb_.isDeleted.equals(false);

    if (from != null) cond = cond & TransactionOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & TransactionOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    if (companyId != null && companyId > 0) cond = cond & TransactionOb_.companyId.equals(companyId);
    if (accountId != null && accountId > 0) cond = cond & TransactionOb_.accountId.equals(accountId);
    if (type != null && type.isNotEmpty) cond = cond & TransactionOb_.type.equals(type);
    if (categoryId != null && categoryId > 0) cond = cond & TransactionOb_.categoryId.equals(categoryId);

    var results = _box.query(cond).order(TransactionOb_.date).build().find();

    if (searchText != null && searchText.isNotEmpty) {
      final lower = searchText.toLowerCase();
      results = results
          .where((t) =>
              t.description.toLowerCase().contains(lower) ||
              t.note.toLowerCase().contains(lower))
          .toList();
    }

    return results;
  }

  int putTransaction(TransactionOb tx) => _box.put(tx);
  TransactionOb? getTransaction(int id) => _box.get(id);

  double getTotalByType(
    String type, {
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? companyId,
  }) {
    Condition<TransactionOb> cond =
        TransactionOb_.isDeleted.equals(false) & TransactionOb_.type.equals(type);

    if (from != null) cond = cond & TransactionOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & TransactionOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    if (accountId != null && accountId > 0) cond = cond & TransactionOb_.accountId.equals(accountId);
    if (companyId != null && companyId > 0) cond = cond & TransactionOb_.companyId.equals(companyId);

    final results = _box.query(cond).build().find();
    return results.fold(0.0, (sum, t) => sum + t.amount);
  }
}
