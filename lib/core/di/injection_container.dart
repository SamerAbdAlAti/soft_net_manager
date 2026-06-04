import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../seeding/excel_data_seeder.dart';
import '../state/data_changed_notifier.dart';
import '../state/date_range_cubit.dart';
import '../state/font_scale_cubit.dart';

import '../../features/backup/data/repositories/backup_repository_impl.dart';
import '../../features/backup/domain/repositories/backup_repository.dart';
import '../../features/backup/domain/usecases/backup_usecases.dart';
import '../../features/backup/presentation/cubit/backup_cubit.dart';
import '../../features/dashboard/domain/usecases/dashboard_usecases.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/linked_outflows/domain/usecases/linked_outflows_usecases.dart';
import '../../features/linked_outflows/presentation/cubit/linked_outflows_cubit.dart';
import '../../features/lookups/data/datasources/lookups_local_datasource.dart';
import '../../features/lookups/data/repositories/lookups_repository_impl.dart';
import '../../features/lookups/domain/repositories/lookups_repository.dart';
import '../../features/lookups/domain/usecases/lookups_usecases.dart';
import '../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../features/reports/domain/usecases/reports_usecases.dart';
import '../../features/reports/presentation/cubit/reports_cubit.dart';
import '../../features/transactions/data/datasources/transactions_local_datasource.dart';
import '../../features/transactions/data/repositories/transactions_repository_impl.dart';
import '../../features/transactions/domain/repositories/transactions_repository.dart';
import '../../features/transactions/domain/usecases/transaction_usecases.dart';
import '../../features/transactions/presentation/cubit/transactions_cubit.dart';
import '../../features/transfers/data/datasources/transfers_local_datasource.dart';
import '../../features/transfers/data/repositories/transfers_repository_impl.dart';
import '../../features/transfers/domain/repositories/transfers_repository.dart';
import '../../features/transfers/domain/usecases/transfer_usecases.dart';
import '../../features/transfers/presentation/cubit/transfers_cubit.dart';
import '../../features/ziad_cards/data/datasources/ziad_cards_local_datasource.dart';
import '../../features/ziad_cards/data/repositories/ziad_cards_repository_impl.dart';
import '../../features/ziad_cards/domain/repositories/ziad_cards_repository.dart';
import '../../features/ziad_cards/domain/usecases/ziad_card_usecases.dart';
import '../../features/ziad_cards/presentation/cubit/ziad_cards_cubit.dart';
import '../../features/loans/data/datasources/loans_local_datasource.dart';
import '../../features/loans/data/repositories/loans_repository_impl.dart';
import '../../features/loans/domain/repositories/loans_repository.dart';
import '../../features/loans/domain/usecases/loans_usecases.dart';
import '../../features/loans/presentation/cubit/loans_cubit.dart';
import '../../features/profit_distribution/data/datasources/distribution_local_datasource.dart';
import '../../features/profit_distribution/data/repositories/distribution_repository_impl.dart';
import '../../features/profit_distribution/domain/repositories/distribution_repository.dart';
import '../../features/profit_distribution/domain/usecases/distribution_usecases.dart';
import '../../features/profit_distribution/presentation/cubit/distribution_cubit.dart';
import '../../objectbox/objectbox_store.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // External
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  // ── Global state ──────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => DataChangedNotifier());
  sl.registerLazySingleton(() => DateRangeCubit(sl<SharedPreferences>()));
  sl.registerLazySingleton(() => FontScaleCubit(sl<SharedPreferences>()));

  // ObjectBox store (registered after creation in main)
  // sl.registerSingleton<ObjectBoxStore>(store); — done in main.dart

  // ── Excel seeder ──────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => ExcelDataSeeder(sl<ObjectBoxStore>(), sl<SharedPreferences>()));

  // ── Data sources ──────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => LookupsLocalDatasource(sl<ObjectBoxStore>(), sl<SharedPreferences>()));
  sl.registerLazySingleton(() => TransactionsLocalDatasource(sl<ObjectBoxStore>()));
  sl.registerLazySingleton(() => TransfersLocalDatasource(sl<ObjectBoxStore>()));
  sl.registerLazySingleton(() => ZiadCardsLocalDatasource(sl<ObjectBoxStore>()));
  sl.registerLazySingleton(() => LoansLocalDatasource(sl<ObjectBoxStore>()));
  sl.registerLazySingleton(() => DistributionLocalDatasource(sl<ObjectBoxStore>()));

  // ── Repositories ──────────────────────────────────────────────────────────
  sl.registerLazySingleton<LookupsRepository>(() => LookupsRepositoryImpl(sl()));
  sl.registerLazySingleton<TransactionsRepository>(() => TransactionsRepositoryImpl(sl()));
  sl.registerLazySingleton<TransfersRepository>(() => TransfersRepositoryImpl(sl()));
  sl.registerLazySingleton<ZiadCardsRepository>(() => ZiadCardsRepositoryImpl(sl()));
  sl.registerLazySingleton<LoansRepository>(() => LoansRepositoryImpl(sl()));
  sl.registerLazySingleton<DistributionRepository>(() => DistributionRepositoryImpl(sl()));
  sl.registerLazySingleton<BackupRepository>(() => BackupRepositoryImpl(sl()));

  // ── Use cases ─────────────────────────────────────────────────────────────
  // Lookups
  sl.registerLazySingleton(() => GetCompanies(sl()));
  sl.registerLazySingleton(() => AddCompany(sl()));
  sl.registerLazySingleton(() => UpdateCompany(sl()));
  sl.registerLazySingleton(() => DeleteCompany(sl()));
  sl.registerLazySingleton(() => GetAccounts(sl()));
  sl.registerLazySingleton(() => AddAccount(sl()));
  sl.registerLazySingleton(() => UpdateAccount(sl()));
  sl.registerLazySingleton(() => DeleteAccount(sl()));
  sl.registerLazySingleton(() => GetCurrencies(sl()));
  sl.registerLazySingleton(() => AddCurrency(sl()));
  sl.registerLazySingleton(() => UpdateCurrency(sl()));
  sl.registerLazySingleton(() => DeleteCurrency(sl()));
  sl.registerLazySingleton(() => GetCategories(sl()));
  sl.registerLazySingleton(() => AddCategory(sl()));
  sl.registerLazySingleton(() => UpdateCategory(sl()));
  sl.registerLazySingleton(() => DeleteCategory(sl()));
  sl.registerLazySingleton(() => SeedInitialData(sl()));

  // Transactions
  sl.registerLazySingleton(() => GetTransactions(sl()));
  sl.registerLazySingleton(() => AddTransaction(sl()));
  sl.registerLazySingleton(() => UpdateTransaction(sl()));
  sl.registerLazySingleton(() => DeleteTransaction(sl()));

  // Transfers
  sl.registerLazySingleton(() => GetTransfers(sl()));
  sl.registerLazySingleton(() => AddTransfer(sl()));
  sl.registerLazySingleton(() => UpdateTransfer(sl()));
  sl.registerLazySingleton(() => DeleteTransfer(sl()));
  sl.registerLazySingleton(() => UpdateTransferStatus(sl()));

  // Ziad cards
  sl.registerLazySingleton(() => GetZiadCards(sl()));
  sl.registerLazySingleton(() => AddZiadCard(sl()));
  sl.registerLazySingleton(() => UpdateZiadCard(sl()));
  sl.registerLazySingleton(() => DeleteZiadCard(sl()));

  // Loans
  sl.registerLazySingleton(() => GetPartners(sl()));
  sl.registerLazySingleton(() => AddPartner(sl()));
  sl.registerLazySingleton(() => UpdatePartner(sl()));
  sl.registerLazySingleton(() => DeletePartner(sl()));
  sl.registerLazySingleton(() => GetLoanEntries(sl()));
  sl.registerLazySingleton(() => AddLoanEntry(sl()));
  sl.registerLazySingleton(() => UpdateLoanEntry(sl()));
  sl.registerLazySingleton(() => DeleteLoanEntry(sl()));
  sl.registerLazySingleton(() => GetPartnerLoanBalance(sl()));
  sl.registerLazySingleton(() => GetTotalLoanBalance(sl()));
  sl.registerLazySingleton(() => GetTotalRepayments(sl()));

  // Distribution
  sl.registerLazySingleton(() => GetDistributions(sl()));
  sl.registerLazySingleton(() => AddDistribution(sl()));
  sl.registerLazySingleton(() => DeleteDistribution(sl()));
  sl.registerLazySingleton(() => GetPaymentsForDistribution(sl()));
  sl.registerLazySingleton(() => AddPayment(sl()));
  sl.registerLazySingleton(() => UpdatePayment(sl()));

  // Dashboard / reports / linked
  sl.registerLazySingleton(() => GetDashboardData(
        txRepo: sl(), transferRepo: sl(), ziadRepo: sl(), lookupsRepo: sl()));
  sl.registerLazySingleton(() => GetLinkedOutflows(transferRepo: sl(), ziadRepo: sl()));
  sl.registerLazySingleton(() => GetReportsData(
        txRepo: sl(), transferRepo: sl(), ziadRepo: sl(), lookupsRepo: sl()));

  // Backup
  sl.registerLazySingleton(() => CreateBackup(sl()));
  sl.registerLazySingleton(() => RestoreBackup(sl()));
  sl.registerLazySingleton(() => GetLastBackupDate(sl()));

  // ── Cubits (factories — new instance per use) ─────────────────────────────
  sl.registerFactory(() => LookupsCubit(
        getCompanies: sl(), addCompany: sl(), updateCompany: sl(), deleteCompany: sl(),
        getAccounts: sl(), addAccount: sl(), updateAccount: sl(), deleteAccount: sl(),
        getCurrencies: sl(), addCurrency: sl(), updateCurrency: sl(), deleteCurrency: sl(),
        getCategories: sl(), addCategory: sl(), updateCategory: sl(), deleteCategory: sl(),
      ));

  sl.registerFactory(() => TransactionsCubit(
        getTransactions: sl(), addTransaction: sl(),
        updateTransaction: sl(), deleteTransaction: sl(),
        notifier: sl(),
      ));

  sl.registerFactory(() => TransfersCubit(
        getTransfers: sl(), addTransfer: sl(), updateTransfer: sl(),
        deleteTransfer: sl(), updateTransferStatus: sl(),
        notifier: sl(),
      ));

  sl.registerFactory(() => ZiadCardsCubit(
        getZiadCards: sl(), addZiadCard: sl(),
        updateZiadCard: sl(), deleteZiadCard: sl(),
        notifier: sl(),
      ));

  sl.registerFactory(() => LoansCubit(
        getLoanEntries: sl(), addLoanEntry: sl(), updateLoanEntry: sl(), deleteLoanEntry: sl(),
        getPartners: sl(), addPartner: sl(), updatePartner: sl(), deletePartner: sl(),
        notifier: sl(),
      ));

  sl.registerFactory(() => DistributionCubit(
        getDistributions: sl(), addDistribution: sl(), deleteDistribution: sl(),
        getPaymentsForDistribution: sl(), addPayment: sl(), updatePayment: sl(),
        getReportsData: sl(), getPartners: sl(),
        getPartnerLoanBalance: sl(), addLoanEntry: sl(),
        addTransaction: sl(), notifier: sl(), prefs: sl(),
      ));

  sl.registerFactory(() => DashboardCubit(
        getDashboardData: sl(), getTotalRepayments: sl(),
        getTotalLoanBalance: sl(), prefs: sl()));
  sl.registerFactory(() => LinkedOutflowsCubit(getLinkedOutflows: sl()));
  sl.registerFactory(() => ReportsCubit(
        getReportsData: sl(), getTotalLoanBalance: sl(), prefs: sl()));
  sl.registerFactory(() => BackupCubit(
        createBackup: sl(), restoreBackup: sl(), getLastBackupDate: sl()));
}
