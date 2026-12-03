import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'controllers/flatmate_controller.dart';
import 'controllers/settings_controller.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/minimal_components.dart';
import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/flat_onboarding_screen.dart';
import 'screens/main_shell.dart';
import 'services/firebase_repository.dart';
import 'services/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  } catch (_) {}

  final settingsController = SettingsController();
  await settingsController.load();
  await LocalNotificationService.instance.init();

  final firebaseRepository = FirebaseRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>.value(
          value: settingsController,
        ),
        ChangeNotifierProvider<FlatMateController>(
          create: (_) => FlatMateController(
            repository: firebaseRepository,
            settings: settingsController,
          ),
        ),
      ],
      child: const FlatMateApp(),
    ),
  );
}

class FlatMateApp extends StatelessWidget {
  const FlatMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final s = settings.strings;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: s.appName,
      locale: const Locale('bn', 'BD'),
      supportedLocales: const [
        Locale('bn', 'BD'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: settings.themeMode,
      theme: AppTheme.build(
        palette: FlatMatePalette.light,
        isBangla: settings.isBangla,
      ),
      darkTheme: AppTheme.build(
        palette: FlatMatePalette.dark,
        isBangla: settings.isBangla,
      ),
      home: const _RootRouter(),
    );
  }
}

class _RootRouter extends StatefulWidget {
  const _RootRouter();

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<FlatMateController>().onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<FlatMateController>();
    final s = context.watch<SettingsController>().strings;

    if (ctrl.isInitializing ||
        (ctrl.isAuthenticated && ctrl.isLoadingFlat && !ctrl.hasActiveFlat)) {
      return Scaffold(
        body: MinimalLoadingState(label: s.loadingLabel),
      );
    }

    if (!ctrl.isAuthenticated) {
      return const AuthScreen();
    }

    if (!ctrl.hasActiveFlat) {
      return const FlatOnboardingScreen();
    }

    return const MainShell();
  }
}
