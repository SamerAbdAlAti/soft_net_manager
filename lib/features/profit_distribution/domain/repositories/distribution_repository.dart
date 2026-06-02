import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/distribution_entity.dart';
import '../entities/partner_payment_entity.dart';

abstract class DistributionRepository {
  Future<Either<Failure, List<DistributionEntity>>> getDistributions();
  Future<Either<Failure, DistributionEntity>> addDistribution(DistributionEntity d);
  Future<Either<Failure, void>> deleteDistribution(int id);

  Future<Either<Failure, List<PartnerPaymentEntity>>> getPaymentsForDistribution(int distributionId);
  Future<Either<Failure, PartnerPaymentEntity>> addPayment(PartnerPaymentEntity p);
  Future<Either<Failure, PartnerPaymentEntity>> updatePayment(PartnerPaymentEntity p);
}
