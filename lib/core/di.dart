import 'package:get_it/get_it.dart';

import '../data/db/database_service.dart';
import '../data/repositories/feedback_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/biometric_service.dart';
import '../data/services/export_service.dart';
import '../data/services/storage_service.dart';

final sl = GetIt.instance;

/// Registers every service once. Widgets and BLoCs never construct services
/// themselves; they resolve them from the locator, which keeps them testable.
void setupDependencies() {
  sl
    ..registerLazySingleton<DatabaseService>(() => DatabaseService())
    ..registerLazySingleton<StorageService>(() => StorageService())
    ..registerLazySingleton<BiometricService>(() => BiometricService())
    ..registerLazySingleton<AuthService>(() => AuthService(sl()))
    ..registerLazySingleton<ExportService>(() => ExportService(sl()))
    ..registerLazySingleton<FeedbackRepository>(() => FeedbackRepository(sl(), sl()));
}
