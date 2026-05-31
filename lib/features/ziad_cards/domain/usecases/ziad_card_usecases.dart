import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/ziad_card_entity.dart';
import '../repositories/ziad_cards_repository.dart';

class GetZiadCards {
  final ZiadCardsRepository repository;
  GetZiadCards(this.repository);

  Future<Either<Failure, List<ZiadCardEntity>>> call({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? searchText,
  }) =>
      repository.getZiadCards(
        from: from,
        to: to,
        companyId: companyId,
        accountId: accountId,
        searchText: searchText,
      );
}

class AddZiadCard {
  final ZiadCardsRepository repository;
  AddZiadCard(this.repository);
  Future<Either<Failure, ZiadCardEntity>> call(ZiadCardEntity card) =>
      repository.addZiadCard(card);
}

class UpdateZiadCard {
  final ZiadCardsRepository repository;
  UpdateZiadCard(this.repository);
  Future<Either<Failure, ZiadCardEntity>> call(ZiadCardEntity card) =>
      repository.updateZiadCard(card);
}

class DeleteZiadCard {
  final ZiadCardsRepository repository;
  DeleteZiadCard(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteZiadCard(id);
}
