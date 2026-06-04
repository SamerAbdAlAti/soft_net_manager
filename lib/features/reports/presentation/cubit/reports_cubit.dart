import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../features/loans/domain/usecases/loans_usecases.dart';
import '../../domain/usecases/reports_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class ReportsState extends Equatable {
  const ReportsState();
  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {
  const ReportsInitial();
}

class ReportsLoading extends ReportsState {
  const ReportsLoading();
}

class ReportsLoaded extends ReportsState {
  final Map<String, dynamic> data;
  const ReportsLoaded(this.data);
  @override
  List<Object?> get props => [data];
}

class ReportsError extends ReportsState {
  final String message;
  const ReportsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class ReportsCubit extends Cubit<ReportsState> {
  final GetReportsData getReportsData;
  final GetTotalLoanBalance getTotalLoanBalance;
  final SharedPreferences prefs;

  ReportsCubit({
    required this.getReportsData,
    required this.getTotalLoanBalance,
    required this.prefs,
  }) : super(const ReportsInitial());

  Future<void> load({required DateTime from, required DateTime to}) async {
    emit(const ReportsLoading());
    try {
      final data = await getReportsData(from: from, to: to);

      // If "loans as income" is enabled, adjust income and net in the data map
      if (prefs.getBool(AppConstants.loansAsIncomeKey) ?? false) {
        final loanBalance = (await getTotalLoanBalance()).getOrElse(() => 0.0);
        if (loanBalance > 0) {
          final currentIncome = (data['income'] as double?) ?? 0.0;
          final currentNet    = (data['net']    as double?) ?? 0.0;
          data['income']      = currentIncome + loanBalance;
          data['net']         = currentNet    + loanBalance;
          data['loanIncome']  = loanBalance;
        }
      }

      emit(ReportsLoaded(data));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }
}
