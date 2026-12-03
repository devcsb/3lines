import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart'
    show
        FlutterError,
        LicenseEntryWithLineBreaks,
        LicenseRegistry,
        TargetPlatform,
        defaultTargetPlatform,
        kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../core/services/photo_service.dart';
import '../data/database/app_database.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../features/lock/lock_screen.dart';
import '../app.dart';

const appLogName = '3lines';

Future<void> bootstrapAndRun() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorLogging();
  _registerBundledLicenses();

  await initializeDateFormatting('ko', null);

  final db = AppDatabase();
  final settingsRepo = SettingsRepository(db);
  final platform = defaultTargetPlatform;
  final isMobile =
      !kIsWeb &&
      (platform == TargetPlatform.iOS || platform == TargetPlatform.android);
  // 첫 화면에서 잠금, 온보딩, 저장된 테마가 뒤늦게 바뀌는 것을 막는다.
  final (biometricEnabled, onboardingDone, themeSetting) = await (
    settingsRepo.isBiometricLockEnabled(),
    settingsRepo.isOnboardingDone(),
    isMobile
        ? settingsRepo.getThemeMode()
        : Future<String>.value(ThemeMode.system.name),
  ).wait;
  final initialThemeMode =
      ThemeMode.values.asNameMap()[themeSetting] ?? ThemeMode.system;

  final photoService = PhotoService();
  unawaited(
    cleanupStartupPhotos(photoService, EntryRepository(db).getAllPhotoPaths),
  );

  runApp(
    ProviderScope(
      observers: const [AppProviderObserver()],
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        photoServiceProvider.overrideWithValue(photoService),
        biometricLockStateProvider.overrideWith((ref) => biometricEnabled),
        initialBiometricEnabledProvider.overrideWithValue(biometricEnabled),
        initialOnboardingDoneProvider.overrideWithValue(onboardingDone),
      ],
      child: ThreeLinesApp(initialThemeMode: initialThemeMode),
    ),
  );
}

void logUncaughtZoneError(Object error, StackTrace stack) {
  developer.log(
    'Uncaught zone error',
    name: appLogName,
    error: error,
    stackTrace: stack,
  );
}

void _installErrorLogging() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    developer.log(
      'FlutterError',
      name: appLogName,
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    developer.log(
      'PlatformDispatcher error',
      name: appLogName,
      error: error,
      stackTrace: stack,
    );
    return true;
  };
}

void _registerBundledLicenses() {
  LicenseRegistry.addLicense(() async* {
    final nanum = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['NanumMyeongjo (나눔명조)'], nanum);
    final noto = await rootBundle.loadString('assets/fonts/NotoSans-OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Noto Sans'], noto);
  });
}

final class AppProviderObserver extends ProviderObserver {
  const AppProviderObserver();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      'Provider failed: ${context.provider.name ?? context.provider.runtimeType}',
      name: appLogName,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

Future<void> cleanupStartupPhotos(
  PhotoService photoService,
  Future<List<String>> Function() readPhotoPaths,
) async {
  photoService.beginStartupCleanupProtection();
  try {
    final validPaths = (await readPhotoPaths()).toSet();
    await photoService.cleanupOrphanedPhotos(validPaths);
  } catch (_) {
    developer.log('Startup photo cleanup skipped', name: appLogName);
  } finally {
    photoService.endStartupCleanupProtection();
  }
}
