import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:dartz/dartz.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/repositories/backup_repository.dart';

class BackupRepositoryImpl implements BackupRepository {
  final SharedPreferences _prefs;
  BackupRepositoryImpl(this._prefs);

  @override
  Future<Either<Failure, String>> createBackup({String? savePath}) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final dbDir = Directory(p.join(docsDir.path, 'objectbox'));

      final String zipPath;
      if (savePath != null) {
        zipPath = savePath;
      } else {
        final backupDir = Directory(p.join(docsDir.path, 'backups'));
        if (!backupDir.existsSync()) backupDir.createSync(recursive: true);
        final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
        zipPath = p.join(backupDir.path, 'backup_$timestamp.zip');
      }

      final encoder = ZipFileEncoder();
      encoder.create(zipPath);

      if (dbDir.existsSync()) {
        for (final file in dbDir.listSync(recursive: true).whereType<File>()) {
          final relativePath = p.relative(file.path, from: docsDir.path);
          encoder.addFile(file, relativePath);
        }
      }

      // Also back up images
      final imagesDir = Directory(p.join(docsDir.path, 'images'));
      if (imagesDir.existsSync()) {
        for (final file in imagesDir.listSync(recursive: true).whereType<File>()) {
          final relativePath = p.relative(file.path, from: docsDir.path);
          encoder.addFile(file, relativePath);
        }
      }

      encoder.close();
      await _prefs.setString(AppConstants.lastBackupKey, DateTime.now().toIso8601String());
      return Right(zipPath);
    } catch (e) {
      return Left(FileFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> restoreBackup(String zipPath) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final bytes = File(zipPath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);
      extractArchiveToDisk(archive, docsDir.path);
      return const Right(null);
    } catch (e) {
      return Left(FileFailure(e.toString()));
    }
  }

  @override
  Future<String?> getLastBackupDate() async {
    return _prefs.getString(AppConstants.lastBackupKey);
  }
}
