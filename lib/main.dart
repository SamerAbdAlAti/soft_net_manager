import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:window_manager/window_manager.dart';

import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/lookups/data/datasources/lookups_local_datasource.dart';
import 'objectbox/objectbox_store.dart';
import 'shared/widgets/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  const windowOptions = WindowOptions(
    minimumSize: Size(1024, 768),
    size: Size(1280, 800),
    center: true,
    title: 'شبكة سوفت - إدارة مالية',
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal,
  );
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  final store = await ObjectBoxStore.create();
  sl.registerSingleton<ObjectBoxStore>(store);

  await initDependencies();

  final lookupsDs = sl<LookupsLocalDatasource>();
  if (!lookupsDs.isSeedingDone()) await lookupsDs.seedInitialData();
  lookupsDs.cleanupDuplicates();

  runApp(const SoftNetApp());
}

class SoftNetApp extends StatelessWidget {
  const SoftNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ThemeCubit(sl()),
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              title: 'شبكة سوفت - إدارة مالية',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const AppShell(),
            ),
          );
        },
      ),
    );
  }
}
