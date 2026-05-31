import '../../../lookups/domain/entities/account.dart';
import '../../../lookups/domain/entities/company.dart';
import '../../../lookups/domain/repositories/lookups_repository.dart';
import '../../../transactions/domain/repositories/transactions_repository.dart';
import '../../../transfers/domain/repositories/transfers_repository.dart';
import '../../../ziad_cards/domain/repositories/ziad_cards_repository.dart';

class DashboardData {
  final double income;
  final double txExpenses;
  final double confirmedTransfers;
  final double ziadTotal;
  final int transactionCount;
  final double allIncome;
  final double allTxExpenses;
  final double allConfirmedTransfers;
  final double allZiad;
  final List<Account> accounts;
  final List<Company> companies;
  final Map<int, double> accountBalances;
  final Map<int, double> companyBalances;

  const DashboardData({
    required this.income,
    required this.txExpenses,
    required this.confirmedTransfers,
    required this.ziadTotal,
    required this.transactionCount,
    required this.allIncome,
    required this.allTxExpenses,
    required this.allConfirmedTransfers,
    required this.allZiad,
    required this.accounts,
    required this.companies,
    required this.accountBalances,
    required this.companyBalances,
  });

  double get netPeriod => income - txExpenses - confirmedTransfers - ziadTotal;
  double get totalBalance => allIncome - allTxExpenses - allConfirmedTransfers - allZiad;
  double get totalExpenses => txExpenses + confirmedTransfers + ziadTotal;
}

class GetDashboardData {
  final TransactionsRepository txRepo;
  final TransfersRepository transferRepo;
  final ZiadCardsRepository ziadRepo;
  final LookupsRepository lookupsRepo;

  GetDashboardData({
    required this.txRepo,
    required this.transferRepo,
    required this.ziadRepo,
    required this.lookupsRepo,
  });

  Future<DashboardData> call({required DateTime from, required DateTime to}) async {
    // Period totals
    final income = (await txRepo.getTotalIncome(from: from, to: to)).getOrElse(() => 0);
    final txExpenses = (await txRepo.getTotalExpenses(from: from, to: to)).getOrElse(() => 0);
    final confirmedTransfers = (await transferRepo.getTotalConfirmedTransfers(from: from, to: to)).getOrElse(() => 0);
    final ziadTotal = (await ziadRepo.getTotalZiadCards(from: from, to: to)).getOrElse(() => 0);
    final txList = (await txRepo.getTransactions(from: from, to: to)).getOrElse(() => []);
    final transactionCount = txList.length;

    // All-time totals for balance card
    final allIncome = (await txRepo.getTotalIncome()).getOrElse(() => 0);
    final allTxExpenses = (await txRepo.getTotalExpenses()).getOrElse(() => 0);
    final allConfirmedTransfers = (await transferRepo.getTotalConfirmedTransfers()).getOrElse(() => 0);
    final allZiad = (await ziadRepo.getTotalZiadCards()).getOrElse(() => 0);

    final accounts = (await lookupsRepo.getAccounts()).getOrElse(() => []);
    final companies = (await lookupsRepo.getCompanies()).getOrElse(() => []);

    // Per-account balances (all time)
    final accountBalances = <int, double>{};
    for (final account in accounts) {
      final ai = (await txRepo.getTotalIncome(accountId: account.id)).getOrElse(() => 0);
      final ae = (await txRepo.getTotalExpenses(accountId: account.id)).getOrElse(() => 0);
      final at = (await transferRepo.getTotalConfirmedTransfers(accountId: account.id)).getOrElse(() => 0);
      final az = (await ziadRepo.getTotalZiadCards(accountId: account.id)).getOrElse(() => 0);
      accountBalances[account.id] = ai - ae - at - az;
    }

    // Per-company balances (all time)
    final companyBalances = <int, double>{};
    for (final company in companies) {
      final ci = (await txRepo.getTotalIncome(companyId: company.id)).getOrElse(() => 0);
      final ce = (await txRepo.getTotalExpenses(companyId: company.id)).getOrElse(() => 0);
      final ct = (await transferRepo.getTotalConfirmedTransfers(companyId: company.id)).getOrElse(() => 0);
      final cz = (await ziadRepo.getTotalZiadCards(companyId: company.id)).getOrElse(() => 0);
      companyBalances[company.id] = ci - ce - ct - cz;
    }

    return DashboardData(
      income: income,
      txExpenses: txExpenses,
      confirmedTransfers: confirmedTransfers,
      ziadTotal: ziadTotal,
      transactionCount: transactionCount,
      allIncome: allIncome,
      allTxExpenses: allTxExpenses,
      allConfirmedTransfers: allConfirmedTransfers,
      allZiad: allZiad,
      accounts: accounts,
      companies: companies,
      accountBalances: accountBalances,
      companyBalances: companyBalances,
    );
  }
}
