import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transfer_entity.dart';

abstract class TransfersRepository {
  Future<Either<Failure, List<TransferEntity>>> getTransfers({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? status,
    String? searchText,
  });

  Future<Either<Failure, TransferEntity>> addTransfer(TransferEntity transfer);
  Future<Either<Failure, TransferEntity>> updateTransfer(TransferEntity transfer);
  Future<Either<Failure, void>> deleteTransfer(int id);
  Future<Either<Failure, TransferEntity>> updateStatus(int id, String status);

  Future<Either<Failure, double>> getTotalConfirmedTransfers({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? companyId,
  });
}
