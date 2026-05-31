import '../../../transfers/domain/entities/transfer_entity.dart';
import '../../../transfers/domain/repositories/transfers_repository.dart';
import '../../../ziad_cards/domain/entities/ziad_card_entity.dart';
import '../../../ziad_cards/domain/repositories/ziad_cards_repository.dart';

class GetLinkedOutflows {
  final TransfersRepository transferRepo;
  final ZiadCardsRepository ziadRepo;

  GetLinkedOutflows({required this.transferRepo, required this.ziadRepo});

  Future<Map<String, dynamic>> call({DateTime? from, DateTime? to}) async {
    final transfers = await transferRepo.getTransfers(
      from: from, to: to, status: 'تم التحويل',
    );
    final ziadCards = await ziadRepo.getZiadCards(from: from, to: to);

    final List<TransferEntity> confirmedTransfers =
        transfers.getOrElse(() => []);
    final List<ZiadCardEntity> cards = ziadCards.getOrElse(() => []);

    final transferTotal = confirmedTransfers.fold(0.0, (s, t) => s + t.amount);
    final ziadTotal = cards.fold(0.0, (s, c) => s + c.amount);

    return {
      'confirmedTransfers': confirmedTransfers,
      'ziadCards': cards,
      'transferTotal': transferTotal,
      'ziadTotal': ziadTotal,
      'grandTotal': transferTotal + ziadTotal,
    };
  }
}
