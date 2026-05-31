import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  ReportsCubit({required this.getReportsData}) : super(const ReportsInitial());

  Future<void> load({required DateTime from, required DateTime to}) async {
    emit(const ReportsLoading());
    try {
      final data = await getReportsData(from: from, to: to);
      emit(ReportsLoaded(data));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }
}
