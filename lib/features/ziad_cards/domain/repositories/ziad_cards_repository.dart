import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/ziad_card_entity.dart';

abstract class ZiadCardsRepository {
  Future<Either<Failure, List<ZiadCardEntity>>> getZiadCards({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? searchText,
  });

  Future<Either<Failure, ZiadCardEntity>> addZiadCard(ZiadCardEntity card);
  Future<Either<Failure, ZiadCardEntity>> updateZiadCard(ZiadCardEntity card);
  Future<Either<Failure, void>> deleteZiadCard(int id);

  Future<Either<Failure, double>> getTotalZiadCards({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? companyId,
  });
}
