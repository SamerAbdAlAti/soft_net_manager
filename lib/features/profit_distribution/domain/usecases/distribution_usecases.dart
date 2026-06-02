import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/distribution_entity.dart';
import '../entities/partner_payment_entity.dart';
import '../repositories/distribution_repository.dart';

class GetDistributions {
  final DistributionRepository repository;
  GetDistributions(this.repository);
  Future<Either<Failure, List<DistributionEntity>>> call() => repository.getDistributions();
}

class AddDistribution {
  final DistributionRepository repository;
  AddDistribution(this.repository);
  Future<Either<Failure, DistributionEntity>> call(DistributionEntity d) =>
      repository.addDistribution(d);
}

class DeleteDistribution {
  final DistributionRepository repository;
  DeleteDistribution(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteDistribution(id);
}

class GetPaymentsForDistribution {
  final DistributionRepository repository;
  GetPaymentsForDistribution(this.repository);
  Future<Either<Failure, List<PartnerPaymentEntity>>> call(int distributionId) =>
      repository.getPaymentsForDistribution(distributionId);
}

class AddPayment {
  final DistributionRepository repository;
  AddPayment(this.repository);
  Future<Either<Failure, PartnerPaymentEntity>> call(PartnerPaymentEntity p) =>
      repository.addPayment(p);
}

class UpdatePayment {
  final DistributionRepository repository;
  UpdatePayment(this.repository);
  Future<Either<Failure, PartnerPaymentEntity>> call(PartnerPaymentEntity p) =>
      repository.updatePayment(p);
}
