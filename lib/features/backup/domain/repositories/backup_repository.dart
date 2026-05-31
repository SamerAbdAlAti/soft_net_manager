import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';

abstract class BackupRepository {
  Future<Either<Failure, String>> createBackup();
  Future<Either<Failure, void>> restoreBackup(String zipPath);
  Future<String?> getLastBackupDate();
}
