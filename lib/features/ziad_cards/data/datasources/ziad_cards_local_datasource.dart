import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/ziad_card_ob.dart';

class ZiadCardsLocalDatasource {
  final ObjectBoxStore _store;
  late final Box<ZiadCardOb> _box;

  ZiadCardsLocalDatasource(this._store) {
    _box = _store.box<ZiadCardOb>();
  }

  List<ZiadCardOb> getZiadCards({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? searchText,
  }) {
    Condition<ZiadCardOb> cond = ZiadCardOb_.isDeleted.equals(false);

    if (from != null) cond = cond & ZiadCardOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & ZiadCardOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    if (companyId != null && companyId > 0) cond = cond & ZiadCardOb_.companyId.equals(companyId);
    if (accountId != null && accountId > 0) cond = cond & ZiadCardOb_.accountId.equals(accountId);

    var results = _box.query(cond).order(ZiadCardOb_.date).build().find();

    if (searchText != null && searchText.isNotEmpty) {
      final lower = searchText.toLowerCase();
      results = results
          .where((c) =>
              c.description.toLowerCase().contains(lower) ||
              c.note.toLowerCase().contains(lower))
          .toList();
    }

    return results;
  }

  int putZiadCard(ZiadCardOb card) => _box.put(card);
  ZiadCardOb? getZiadCard(int id) => _box.get(id);

  double getTotalZiadCards({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? companyId,
  }) {
    Condition<ZiadCardOb> cond = ZiadCardOb_.isDeleted.equals(false);

    if (from != null) cond = cond & ZiadCardOb_.date.greaterOrEqual(from.millisecondsSinceEpoch);
    if (to != null) cond = cond & ZiadCardOb_.date.lessOrEqual(to.millisecondsSinceEpoch);
    if (accountId != null && accountId > 0) cond = cond & ZiadCardOb_.accountId.equals(accountId);
    if (companyId != null && companyId > 0) cond = cond & ZiadCardOb_.companyId.equals(companyId);

    final results = _box.query(cond).build().find();
    return results.fold(0.0, (sum, c) => sum + c.amount);
  }
}
