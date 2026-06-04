import '../../../lookups/domain/entities/account.dart';
import '../../../lookups/domain/entities/company.dart';
import '../../../lookups/domain/repositories/lookups_repository.dart';
import '../../../transactions/domain/repositories/transactions_repository.dart';
import '../../../transfers/domain/repositories/transfers_repository.dart';
import '../../../ziad_cards/domain/repositories/ziad_cards_repository.dart';

class DashboardData {
  final double txIncome;            // دخل المعاملات (الفترة)
  final double confirmedTransfers;  // الحوالات المؤكدة = دخل (الفترة)
  final double txExpenses;          // مصروفات المعاملات (الفترة)
  final double ziadTotal;           // فواتير البطاقات = مصروفات (الفترة)
  final double repaymentIncome;     // إجمالي السداد للفترة — دائماً كدخل
  final double loanIncome;          // رصيد السلف المتبقي — فقط إذا كان الخيار مفعّلاً
  final int transactionCount;
  final double allTxIncome;
  final double allConfirmedTransfers;
  final double allTxExpenses;
  final double allZiad;
  final double allRepaymentIncome;  // إجمالي السداد الكلي (كل الوقت) — دائماً مضاف للرصيد
  final List<Account> accounts;
  final List<Company> companies;
  final Map<int, double> accountBalances;
  final Map<int, double> companyBalances;

  const DashboardData({
    required this.txIncome,
    required this.confirmedTransfers,
    required this.txExpenses,
    required this.ziadTotal,
    this.repaymentIncome = 0,
    this.loanIncome = 0,
    required this.transactionCount,
    required this.allTxIncome,
    required this.allConfirmedTransfers,
    required this.allTxExpenses,
    required this.allZiad,
    this.allRepaymentIncome = 0,
    required this.accounts,
    required this.companies,
    required this.accountBalances,
    required this.companyBalances,
  });

  // إجمالي دخل الفترة = معاملات + حوالات + سداد (دائماً) + رصيد سلف (اختياري)
  double get income        => txIncome + confirmedTransfers + repaymentIncome + loanIncome;
  double get totalExpenses => txExpenses + ziadTotal;
  double get netPeriod     => income - totalExpenses;
  // الرصيد الكلي = سداد الكلي (دائماً) + رصيد سلف (اختياري)
  double get totalBalance  =>
      (allTxIncome + allConfirmedTransfers + allRepaymentIncome) -
      allTxExpenses - allZiad + loanIncome;

  DashboardData copyWith({
    double? repaymentIncome,
    double? allRepaymentIncome,
    double? loanIncome,
  }) =>
      DashboardData(
        txIncome: txIncome, confirmedTransfers: confirmedTransfers,
        txExpenses: txExpenses, ziadTotal: ziadTotal,
        repaymentIncome: repaymentIncome ?? this.repaymentIncome,
        loanIncome: loanIncome ?? this.loanIncome,
        transactionCount: transactionCount,
        allTxIncome: allTxIncome, allConfirmedTransfers: allConfirmedTransfers,
        allTxExpenses: allTxExpenses, allZiad: allZiad,
        allRepaymentIncome: allRepaymentIncome ?? this.allRepaymentIncome,
        accounts: accounts, companies: companies,
        accountBalances: accountBalances, companyBalances: companyBalances,
      );

  // Keep for backward compat with loanIncome only
  DashboardData withLoanIncome(double amount) => copyWith(loanIncome: amount);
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
    final txIncome           = (await txRepo.getTotalIncome(from: from, to: to)).getOrElse(() => 0);
    final txExpenses         = (await txRepo.getTotalExpenses(from: from, to: to)).getOrElse(() => 0);
    // الحوالات المؤكدة = دخل
    final confirmedTransfers = (await transferRepo.getTotalConfirmedTransfers(from: from, to: to)).getOrElse(() => 0);
    final ziadTotal          = (await ziadRepo.getTotalZiadCards(from: from, to: to)).getOrElse(() => 0);
    final txList             = (await txRepo.getTransactions(from: from, to: to)).getOrElse(() => []);

    // All-time totals for balance card
    final allTxIncome           = (await txRepo.getTotalIncome()).getOrElse(() => 0);
    final allTxExpenses         = (await txRepo.getTotalExpenses()).getOrElse(() => 0);
    final allConfirmedTransfers = (await transferRepo.getTotalConfirmedTransfers()).getOrElse(() => 0);
    final allZiad               = (await ziadRepo.getTotalZiadCards()).getOrElse(() => 0);

    final accounts  = (await lookupsRepo.getAccounts()).getOrElse(() => []);
    final companies = (await lookupsRepo.getCompanies()).getOrElse(() => []);

    // Per-account balances (all time): الحوالات المؤكدة = دخل للحساب
    final accountBalances = <int, double>{};
    for (final account in accounts) {
      final ai = (await txRepo.getTotalIncome(accountId: account.id)).getOrElse(() => 0);
      final ae = (await txRepo.getTotalExpenses(accountId: account.id)).getOrElse(() => 0);
      final at = (await transferRepo.getTotalConfirmedTransfers(accountId: account.id)).getOrElse(() => 0);
      final az = (await ziadRepo.getTotalZiadCards(accountId: account.id)).getOrElse(() => 0);
      accountBalances[account.id] = (ai + at) - ae - az;
    }

    // Per-company balances (all time): الحوالات المؤكدة = دخل للشركة
    final companyBalances = <int, double>{};
    for (final company in companies) {
      final ci = (await txRepo.getTotalIncome(companyId: company.id)).getOrElse(() => 0);
      final ce = (await txRepo.getTotalExpenses(companyId: company.id)).getOrElse(() => 0);
      final ct = (await transferRepo.getTotalConfirmedTransfers(companyId: company.id)).getOrElse(() => 0);
      final cz = (await ziadRepo.getTotalZiadCards(companyId: company.id)).getOrElse(() => 0);
      companyBalances[company.id] = (ci + ct) - ce - cz;
    }

    return DashboardData(
      txIncome:            txIncome,
      confirmedTransfers:  confirmedTransfers,
      txExpenses:          txExpenses,
      ziadTotal:           ziadTotal,
      transactionCount:    txList.length,
      allTxIncome:         allTxIncome,
      allConfirmedTransfers: allConfirmedTransfers,
      allTxExpenses:       allTxExpenses,
      allZiad:             allZiad,
      accounts:            accounts,
      companies:           companies,
      accountBalances:     accountBalances,
      companyBalances:     companyBalances,
    );
  }
}
