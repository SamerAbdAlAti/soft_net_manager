import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transfer_entity.dart';
import '../repositories/transfers_repository.dart';

class GetTransfers {
  final TransfersRepository repository;
  GetTransfers(this.repository);

  Future<Either<Failure, List<TransferEntity>>> call({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? status,
    String? searchText,
  }) =>
      repository.getTransfers(
        from: from,
        to: to,
        companyId: companyId,
        accountId: accountId,
        status: status,
        searchText: searchText,
      );
}

class AddTransfer {
  final TransfersRepository repository;
  AddTransfer(this.repository);
  Future<Either<Failure, TransferEntity>> call(TransferEntity transfer) =>
      repository.addTransfer(transfer);
}

class UpdateTransfer {
  final TransfersRepository repository;
  UpdateTransfer(this.repository);
  Future<Either<Failure, TransferEntity>> call(TransferEntity transfer) =>
      repository.updateTransfer(transfer);
}

class DeleteTransfer {
  final TransfersRepository repository;
  DeleteTransfer(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteTransfer(id);
}

class UpdateTransferStatus {
  final TransfersRepository repository;
  UpdateTransferStatus(this.repository);
  Future<Either<Failure, TransferEntity>> call(int id, String status) =>
      repository.updateStatus(id, status);
}
