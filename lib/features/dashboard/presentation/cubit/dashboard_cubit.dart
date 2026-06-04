import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../features/loans/domain/usecases/loans_usecases.dart';
import '../../domain/usecases/dashboard_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class DashboardState extends Equatable {
  const DashboardState();
  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  final DashboardData data;
  const DashboardLoaded(this.data);
  @override
  List<Object?> get props => [data];
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class DashboardCubit extends Cubit<DashboardState> {
  final GetDashboardData getDashboardData;
  final GetTotalRepayments getTotalRepayments;
  final GetTotalLoanBalance getTotalLoanBalance;
  final SharedPreferences prefs;

  DashboardCubit({
    required this.getDashboardData,
    required this.getTotalRepayments,
    required this.getTotalLoanBalance,
    required this.prefs,
  }) : super(const DashboardInitial());

  Future<void> load({required DateTime from, required DateTime to}) async {
    emit(const DashboardLoading());
    try {
      var data = await getDashboardData(from: from, to: to);

      // إجمالي السداد يُضاف دائماً كدخل بغض النظر عن أي إعداد
      final periodRepayments =
          (await getTotalRepayments(from: from, to: to)).getOrElse(() => 0.0);
      final allRepayments =
          (await getTotalRepayments()).getOrElse(() => 0.0);

      data = data.copyWith(
        repaymentIncome: periodRepayments,
        allRepaymentIncome: allRepayments,
      );

      // رصيد السلف المتبقي — فقط إذا كان الخيار مفعّلاً
      if (prefs.getBool(AppConstants.loansAsIncomeKey) ?? false) {
        final balance = (await getTotalLoanBalance()).getOrElse(() => 0.0);
        data = data.withLoanIncome(balance);
      }

      emit(DashboardLoaded(data));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }
}
