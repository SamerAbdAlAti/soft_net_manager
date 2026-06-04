import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/backup_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class BackupState extends Equatable {
  const BackupState();
  @override
  List<Object?> get props => [];
}

class BackupInitial extends BackupState {
  const BackupInitial();
}

class BackupIdle extends BackupState {
  final String? lastBackupDate;
  const BackupIdle({this.lastBackupDate});
  @override
  List<Object?> get props => [lastBackupDate];
}

class BackupInProgress extends BackupState {
  const BackupInProgress();
}

class BackupSuccess extends BackupState {
  final String path;
  final String? lastBackupDate;
  const BackupSuccess({required this.path, this.lastBackupDate});
  @override
  List<Object?> get props => [path, lastBackupDate];
}

class RestoreSuccess extends BackupState {
  const RestoreSuccess();
}

class BackupFailureState extends BackupState {
  final String message;
  const BackupFailureState(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class BackupCubit extends Cubit<BackupState> {
  final CreateBackup createBackup;
  final RestoreBackup restoreBackup;
  final GetLastBackupDate getLastBackupDate;

  BackupCubit({
    required this.createBackup,
    required this.restoreBackup,
    required this.getLastBackupDate,
  }) : super(const BackupInitial());

  Future<void> loadLastBackup() async {
    final date = await getLastBackupDate();
    emit(BackupIdle(lastBackupDate: date));
  }

  Future<void> backup({String? savePath}) async {
    emit(const BackupInProgress());
    final result = await createBackup(savePath: savePath);
    result.fold(
      (f) => emit(BackupFailureState(f.message)),
      (path) async {
        final date = await getLastBackupDate();
        emit(BackupSuccess(path: path, lastBackupDate: date));
      },
    );
  }

  Future<void> restore(String zipPath) async {
    emit(const BackupInProgress());
    final result = await restoreBackup(zipPath);
    result.fold(
      (f) => emit(BackupFailureState(f.message)),
      (_) => emit(const RestoreSuccess()),
    );
  }
}
