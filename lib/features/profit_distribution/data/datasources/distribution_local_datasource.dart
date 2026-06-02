import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/distribution_ob.dart';
import '../models/partner_payment_ob.dart';

class DistributionLocalDatasource {
  final ObjectBoxStore _store;
  late final Box<DistributionOb> _distributions;
  late final Box<PartnerPaymentOb> _payments;

  DistributionLocalDatasource(this._store) {
    _distributions = _store.box<DistributionOb>();
    _payments = _store.box<PartnerPaymentOb>();
  }

  // ── Distributions ────────────────────────────────────────────────────────────

  List<DistributionOb> getDistributions() {
    return _distributions
        .query(DistributionOb_.isDeleted.equals(false))
        .order(DistributionOb_.createdAt, flags: Order.descending)
        .build()
        .find();
  }

  int putDistribution(DistributionOb d) => _distributions.put(d);
  DistributionOb? getDistribution(int id) => _distributions.get(id);

  // ── Partner payments ─────────────────────────────────────────────────────────

  List<PartnerPaymentOb> getPaymentsForDistribution(int distributionId) {
    return _payments
        .query(PartnerPaymentOb_.isDeleted.equals(false) &
            PartnerPaymentOb_.distributionId.equals(distributionId))
        .build()
        .find();
  }

  List<PartnerPaymentOb> getAllPaymentsForPartner(int partnerId) {
    return _payments
        .query(PartnerPaymentOb_.isDeleted.equals(false) &
            PartnerPaymentOb_.partnerId.equals(partnerId))
        .build()
        .find();
  }

  int putPayment(PartnerPaymentOb p) => _payments.put(p);
  PartnerPaymentOb? getPayment(int id) => _payments.get(id);
}
