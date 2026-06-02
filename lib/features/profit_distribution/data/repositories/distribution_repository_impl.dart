import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/distribution_entity.dart';
import '../../domain/entities/partner_payment_entity.dart';
import '../../domain/repositories/distribution_repository.dart';
import '../datasources/distribution_local_datasource.dart';
import '../models/distribution_ob.dart';
import '../models/partner_payment_ob.dart';

class DistributionRepositoryImpl implements DistributionRepository {
  final DistributionLocalDatasource datasource;
  DistributionRepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, List<DistributionEntity>>> getDistributions() async {
    try {
      return Right(datasource.getDistributions().map(_mapDist).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DistributionEntity>> addDistribution(DistributionEntity d) async {
    try {
      final ob = _toDistOb(d);
      final id = datasource.putDistribution(ob);
      return Right(_mapDist(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDistribution(int id) async {
    try {
      final ob = datasource.getDistribution(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putDistribution(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PartnerPaymentEntity>>> getPaymentsForDistribution(
      int distributionId) async {
    try {
      return Right(datasource
          .getPaymentsForDistribution(distributionId)
          .map(_mapPayment)
          .toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PartnerPaymentEntity>> addPayment(PartnerPaymentEntity p) async {
    try {
      final ob = _toPaymentOb(p);
      final id = datasource.putPayment(ob);
      return Right(_mapPayment(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PartnerPaymentEntity>> updatePayment(PartnerPaymentEntity p) async {
    try {
      final existing = datasource.getPayment(p.id) ?? _toPaymentOb(p);
      existing
        ..cashPaid = p.cashPaid
        ..loanRepayment = p.loanRepayment
        ..accountId = p.accountId
        ..currencyId = p.currencyId
        ..isPaid = p.isPaid
        ..paidDate = p.paidDate
        ..note = p.note;
      datasource.putPayment(existing);
      return Right(p);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ── Mappers ─────────────────────────────────────────────────────────────────

  DistributionEntity _mapDist(DistributionOb ob) => DistributionEntity(
        id: ob.id, fromDate: ob.fromDate, toDate: ob.toDate,
        totalNetProfit: ob.totalNetProfit, note: ob.note,
        createdAt: ob.createdAt, isDeleted: ob.isDeleted);

  DistributionOb _toDistOb(DistributionEntity e) => DistributionOb(
        fromDate: e.fromDate, toDate: e.toDate,
        totalNetProfit: e.totalNetProfit, note: e.note,
        createdAt: e.createdAt)..id = e.id;

  PartnerPaymentEntity _mapPayment(PartnerPaymentOb ob) => PartnerPaymentEntity(
        id: ob.id, distributionId: ob.distributionId, partnerId: ob.partnerId,
        sharePercentage: ob.sharePercentage, calculatedAmount: ob.calculatedAmount,
        cashPaid: ob.cashPaid, loanRepayment: ob.loanRepayment,
        accountId: ob.accountId, currencyId: ob.currencyId,
        isPaid: ob.isPaid, paidDate: ob.paidDate, note: ob.note,
        isDeleted: ob.isDeleted);

  PartnerPaymentOb _toPaymentOb(PartnerPaymentEntity e) => PartnerPaymentOb(
        distributionId: e.distributionId, partnerId: e.partnerId,
        sharePercentage: e.sharePercentage, calculatedAmount: e.calculatedAmount,
        cashPaid: e.cashPaid, loanRepayment: e.loanRepayment,
        accountId: e.accountId, currencyId: e.currencyId,
        isPaid: e.isPaid, paidDate: e.paidDate, note: e.note)..id = e.id;
}
