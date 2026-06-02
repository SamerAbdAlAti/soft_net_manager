import '../../../lookups/domain/repositories/lookups_repository.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/domain/repositories/transactions_repository.dart';
import '../../../transfers/domain/entities/transfer_entity.dart';
import '../../../transfers/domain/repositories/transfers_repository.dart';
import '../../../ziad_cards/domain/entities/ziad_card_entity.dart';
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
    // ── Totals ────────────────────────────────────────────────────────────────
    final income         = await txRepo.getTotalIncome(from: from, to: to);
    final txExpenses     = await txRepo.getTotalExpenses(from: from, to: to);
    final trExpenses     = await transferRepo.getTotalConfirmedTransfers(from: from, to: to);
    final ziadExpenses   = await ziadRepo.getTotalZiadCards(from: from, to: to);

    // ── Lookups ───────────────────────────────────────────────────────────────
    final companies  = (await lookupsRepo.getCompanies(activeOnly: false)).getOrElse(() => []);
    final accounts   = (await lookupsRepo.getAccounts(activeOnly: false)).getOrElse(() => []);
    final categories = (await lookupsRepo.getCategories(activeOnly: false)).getOrElse(() => []);
    final currencies = (await lookupsRepo.getCurrencies(activeOnly: false)).getOrElse(() => []);

    // ── All raw entities ──────────────────────────────────────────────────────
    final txList   = (await txRepo.getTransactions(from: from, to: to)).getOrElse(() => []);
    final trList   = (await transferRepo.getTransfers(from: from, to: to)).getOrElse(() => []);
    final ziadList = (await ziadRepo.getZiadCards(from: from, to: to)).getOrElse(() => []);

    // ── Per-company ───────────────────────────────────────────────────────────
    final companyData = <Map<String, dynamic>>[];
    for (final c in companies) {
      final ci = (await txRepo.getTotalIncome(from: from, to: to, companyId: c.id)).getOrElse(() => 0);
      final ce = (await txRepo.getTotalExpenses(from: from, to: to, companyId: c.id)).getOrElse(() => 0);
      final ct = (await transferRepo.getTotalConfirmedTransfers(from: from, to: to, companyId: c.id)).getOrElse(() => 0);
      final cz = (await ziadRepo.getTotalZiadCards(from: from, to: to, companyId: c.id)).getOrElse(() => 0);
      final exp = ce + ct + cz;
      companyData.add({'name': c.name, 'income': ci, 'expenses': exp, 'net': ci - exp});
    }

    // ── Per-account ───────────────────────────────────────────────────────────
    final accountData = <Map<String, dynamic>>[];
    for (final a in accounts) {
      final ai = (await txRepo.getTotalIncome(from: from, to: to, accountId: a.id)).getOrElse(() => 0);
      final ae = (await txRepo.getTotalExpenses(from: from, to: to, accountId: a.id)).getOrElse(() => 0);
      final at_ = (await transferRepo.getTotalConfirmedTransfers(from: from, to: to, accountId: a.id)).getOrElse(() => 0);
      final az = (await ziadRepo.getTotalZiadCards(from: from, to: to, accountId: a.id)).getOrElse(() => 0);
      final exp = ae + at_ + az;
      accountData.add({'name': a.name, 'income': ai, 'expenses': exp, 'net': ai - exp});
    }

    // ── Per-category (tx expenses only) ───────────────────────────────────────
    final catTotals = <int, double>{};
    for (final tx in txList.where((t) => t.type == 'مصروف')) {
      catTotals[tx.categoryId] = (catTotals[tx.categoryId] ?? 0) + tx.amount;
    }
    final txExpVal = txExpenses.getOrElse(() => 0);
    final categoryData = <Map<String, dynamic>>[];
    for (final e in catTotals.entries) {
      final cat = categories.where((c) => c.id == e.key).firstOrNull;
      categoryData.add({
        'name': cat?.name ?? 'غير مصنف',
        'amount': e.value,
        'percentage': txExpVal > 0 ? (e.value / txExpVal * 100) : 0.0,
      });
    }
    categoryData.sort((a, b) => (b['amount'] as double).compareTo(a['amount'] as double));

    // ── Monthly breakdown ─────────────────────────────────────────────────────
    final monthlyData = _computeMonthly(txList, trList, ziadList);

    // ── Aggregates ────────────────────────────────────────────────────────────
    final incomeVal  = income.getOrElse(() => 0);
    final trExpVal   = trExpenses.getOrElse(() => 0);
    final ziadExpVal = ziadExpenses.getOrElse(() => 0);
    final totalExp   = txExpVal + trExpVal + ziadExpVal;

    return {
      // Aggregates
      'income': incomeVal,
      'txExpenses': txExpVal,
      'transferExpenses': trExpVal,
      'ziadExpenses': ziadExpVal,
      'totalExpenses': totalExp,
      'net': incomeVal - totalExp,
      // Breakdowns
      'companyData': companyData,
      'accountData': accountData,
      'categoryData': categoryData,
      'monthlyData': monthlyData,
      // Raw entities (for detailed tab)
      'transactions': txList,
      'transfers': trList,
      'ziadCards': ziadList,
      // Lookups (for name resolution in PDF + detailed tab)
      'companies': companies,
      'accounts': accounts,
      'currencies': currencies,
      'categories': categories,
    };
  }

  static List<Map<String, dynamic>> _computeMonthly(
    List<TransactionEntity> txList,
    List<TransferEntity> trList,
    List<ZiadCardEntity> zList,
  ) {
    final m = <String, Map<String, double>>{};

    void add(String key, String field, double v) {
      m.putIfAbsent(key, () => {'income': 0, 'txExpenses': 0, 'trExpenses': 0, 'ziadExpenses': 0});
      m[key]![field] = m[key]![field]! + v;
    }

    for (final t in txList) {
      final k = _mk(t.date);
      if (t.type == 'دخل') add(k, 'income', t.amount);
      else add(k, 'txExpenses', t.amount);
    }
    for (final t in trList) {
      if (t.isConfirmed) { add(_mk(t.dateTime), 'trExpenses', t.amount); }
    }
    for (final z in zList) {
      add(_mk(z.date), 'ziadExpenses', z.amount);
    }

    final result = m.entries.map((e) {
      final inc = e.value['income']!;
      final exp = e.value['txExpenses']! + e.value['trExpenses']! + e.value['ziadExpenses']!;
      return {
        'month': e.key,
        'income': inc,
        'txExpenses': e.value['txExpenses']!,
        'trExpenses': e.value['trExpenses']!,
        'ziadExpenses': e.value['ziadExpenses']!,
        'expenses': exp,
        'net': inc - exp,
      };
    }).toList()
      ..sort((a, b) => (a['month'] as String).compareTo(b['month'] as String));

    return result;
  }

  static String _mk(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
}
