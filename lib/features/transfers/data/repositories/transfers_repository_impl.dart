import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/transfer_entity.dart';
import '../../domain/repositories/transfers_repository.dart';
import '../datasources/transfers_local_datasource.dart';
import '../models/transfer_ob.dart';

class TransfersRepositoryImpl implements TransfersRepository {
  final TransfersLocalDatasource datasource;
  TransfersRepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, List<TransferEntity>>> getTransfers({
    DateTime? from, DateTime? to, int? companyId, int? accountId,
    String? status, String? searchText,
  }) async {
    try {
      final obs = datasource.getTransfers(
        from: from, to: to, companyId: companyId, accountId: accountId,
        status: status, searchText: searchText,
      );
      return Right(obs.map(_map).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TransferEntity>> addTransfer(TransferEntity transfer) async {
    try {
      final ob = _toOb(transfer);
      final id = datasource.putTransfer(ob);
      return Right(_map(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TransferEntity>> updateTransfer(TransferEntity transfer) async {
    try {
      final existing = datasource.getTransfer(transfer.id) ?? _toOb(transfer);
      existing
        ..dateTime = transfer.dateTime
        ..fromCompanyId = transfer.fromCompanyId
        ..amount = transfer.amount
        ..currencyId = transfer.currencyId
        ..accountId = transfer.accountId
        ..description = transfer.description
        ..purpose = transfer.purpose
        ..notes = transfer.notes
        ..status = transfer.status
        ..imageFilePath = transfer.imageFilePath;
      datasource.putTransfer(existing);
      return Right(transfer);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTransfer(int id) async {
    try {
      final ob = datasource.getTransfer(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putTransfer(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TransferEntity>> updateStatus(int id, String status) async {
    try {
      final ob = datasource.getTransfer(id);
      if (ob == null) return Left(const DatabaseFailure('Transfer not found'));
      ob.status = status;
      datasource.putTransfer(ob);
      return Right(_map(ob));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalConfirmedTransfers({
    DateTime? from, DateTime? to, int? accountId, int? companyId,
  }) async {
    try {
      return Right(datasource.getTotalConfirmed(from: from, to: to, accountId: accountId, companyId: companyId));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  TransferEntity _map(TransferOb ob) => TransferEntity(
        id: ob.id, dateTime: ob.dateTime, fromCompanyId: ob.fromCompanyId,
        amount: ob.amount, currencyId: ob.currencyId, accountId: ob.accountId,
        description: ob.description, purpose: ob.purpose, notes: ob.notes,
        status: ob.status, imageFilePath: ob.imageFilePath, isDeleted: ob.isDeleted,
      );

  TransferOb _toOb(TransferEntity e) => TransferOb(
        dateTime: e.dateTime, fromCompanyId: e.fromCompanyId, amount: e.amount,
        currencyId: e.currencyId, accountId: e.accountId, description: e.description,
        purpose: e.purpose, notes: e.notes, status: e.status, imageFilePath: e.imageFilePath,
      )..id = e.id;
}
