import '../../../lookups/domain/repositories/lookups_repository.dart';
import '../../../transactions/domain/repositories/transactions_repository.dart';
import '../../../transfers/domain/repositories/transfers_repository.dart';
import '../../../ziad_cards/domain/repositories/ziad_cards_repository.dart';

class GetReportsData {
  final TransactionsRepository txRepo;
  final TransfersRepository transferRepo;
  final ZiadCardsRepository ziadRepo;
  final LookupsRepository lookupsRepo;

  GetReportsData({
    required this.txRepo,
    required this.transferRepo,
    required this.ziadRepo,
    required this.lookupsRepo,
  });

  Future<Map<String, dynamic>> call({required DateTime from, required DateTime to}) async {
    final income = await txRepo.getTotalIncome(from: from, to: to);
    final txExpenses = await txRepo.getTotalExpenses(from: from, to: to);
    final transferExpenses = await transferRepo.getTotalConfirmedTransfers(from: from, to: to);
    final ziadExpenses = await ziadRepo.getTotalZiadCards(from: from, to: to);

    final companies = await lookupsRepo.getCompanies();
    final categories = await lookupsRepo.getCategories(activeOnly: false);

    // Per-company data
    final companyData = <Map<String, dynamic>>[];
    for (final company in companies.getOrElse(() => [])) {
      final ci = await txRepo.getTotalIncome(from: from, to: to, companyId: company.id);
      final ce = await txRepo.getTotalExpenses(from: from, to: to, companyId: company.id);
      final ct = await transferRepo.getTotalConfirmedTransfers(from: from, to: to, companyId: company.id);
      final cz = await ziadRepo.getTotalZiadCards(from: from, to: to, companyId: company.id);
      final cIncome = ci.getOrElse(() => 0);
      final cExpenses = ce.getOrElse(() => 0) + ct.getOrElse(() => 0) + cz.getOrElse(() => 0);
      companyData.add({
        'name': company.name,
        'income': cIncome,
        'expenses': cExpenses,
        'net': cIncome - cExpenses,
      });
    }

    // Per-category tx expenses
    final transactions = await txRepo.getTransactions(from: from, to: to, type: 'مصروف');
    final txList = transactions.getOrElse(() => []);
    final categoryTotals = <int, double>{};
    for (final tx in txList) {
      categoryTotals[tx.categoryId] = (categoryTotals[tx.categoryId] ?? 0) + tx.amount;
    }
    final totalTxExpenses = txExpenses.getOrElse(() => 0);
    final categoryData = <Map<String, dynamic>>[];
    for (final entry in categoryTotals.entries) {
      final cat = categories.getOrElse(() => []).where((c) => c.id == entry.key).firstOrNull;
      categoryData.add({
        'name': cat?.name ?? 'غير مصنف',
        'amount': entry.value,
        'percentage': totalTxExpenses > 0 ? (entry.value / totalTxExpenses * 100) : 0,
      });
    }
    categoryData.sort((a, b) => (b['amount'] as double).compareTo(a['amount'] as double));

    final incomeVal = income.getOrElse(() => 0);
    final txExpVal = txExpenses.getOrElse(() => 0);
    final trExpVal = transferExpenses.getOrElse(() => 0);
    final ziadExpVal = ziadExpenses.getOrElse(() => 0);
    final totalExpenses = txExpVal + trExpVal + ziadExpVal;

    return {
      'income': incomeVal,
      'txExpenses': txExpVal,
      'transferExpenses': trExpVal,
      'ziadExpenses': ziadExpVal,
      'totalExpenses': totalExpenses,
      'net': incomeVal - totalExpenses,
      'companyData': companyData,
      'categoryData': categoryData,
    };
  }
}
