import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/ziad_card_entity.dart';
import '../../domain/repositories/ziad_cards_repository.dart';
import '../datasources/ziad_cards_local_datasource.dart';
import '../models/ziad_card_ob.dart';

class ZiadCardsRepositoryImpl implements ZiadCardsRepository {
  final ZiadCardsLocalDatasource datasource;
  ZiadCardsRepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, List<ZiadCardEntity>>> getZiadCards({
    DateTime? from, DateTime? to, int? companyId, int? accountId, String? searchText,
  }) async {
    try {
      final obs = datasource.getZiadCards(
        from: from, to: to, companyId: companyId, accountId: accountId, searchText: searchText,
      );
      return Right(obs.map(_map).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ZiadCardEntity>> addZiadCard(ZiadCardEntity card) async {
    try {
      final ob = _toOb(card);
      final id = datasource.putZiadCard(ob);
      return Right(_map(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ZiadCardEntity>> updateZiadCard(ZiadCardEntity card) async {
    try {
      final existing = datasource.getZiadCard(card.id) ?? _toOb(card);
      existing
        ..date = card.date
        ..companyId = card.companyId
        ..accountId = card.accountId
        ..amount = card.amount
        ..currencyId = card.currencyId
        ..description = card.description
        ..note = card.note
        ..invoiceFilePath = card.invoiceFilePath;
      datasource.putZiadCard(existing);
      return Right(card);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteZiadCard(int id) async {
    try {
      final ob = datasource.getZiadCard(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putZiadCard(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalZiadCards({
    DateTime? from, DateTime? to, int? accountId, int? companyId,
  }) async {
    try {
      return Right(datasource.getTotalZiadCards(from: from, to: to, accountId: accountId, companyId: companyId));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  ZiadCardEntity _map(ZiadCardOb ob) => ZiadCardEntity(
        id: ob.id, date: ob.date, companyId: ob.companyId, accountId: ob.accountId,
        amount: ob.amount, currencyId: ob.currencyId, description: ob.description,
        note: ob.note, invoiceFilePath: ob.invoiceFilePath, isDeleted: ob.isDeleted,
      );

  ZiadCardOb _toOb(ZiadCardEntity e) => ZiadCardOb(
        date: e.date, companyId: e.companyId, accountId: e.accountId,
        amount: e.amount, currencyId: e.currencyId, description: e.description,
        note: e.note, invoiceFilePath: e.invoiceFilePath,
      )..id = e.id;
}
