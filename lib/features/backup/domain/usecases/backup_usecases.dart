import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/backup_repository.dart';

class CreateBackup {
  final BackupRepository repository;
  CreateBackup(this.repository);
  Future<Either<Failure, String>> call({String? savePath}) =>
      repository.createBackup(savePath: savePath);
}

class RestoreBackup {
  final BackupRepository repository;
  RestoreBackup(this.repository);
  Future<Either<Failure, void>> call(String zipPath) => repository.restoreBackup(zipPath);
}

class GetLastBackupDate {
  final BackupRepository repository;
  GetLastBackupDate(this.repository);
  Future<String?> call() => repository.getLastBackupDate();
}
