import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_ui/shared_ui.dart';
import 'app_state.dart';
import 'screens/login_screen.dart';
import 'screens/user_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox<String>('tailor_cache');
  runApp(EasyLocalization(supportedLocales: const [Locale('en'), Locale('ur')], path: 'packages/shared_ui/assets/translations', fallbackLocale: const Locale('en'), child: const ProviderScope(child: UserApp())));
}

class UserApp extends ConsumerWidget {
  const UserApp({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return MaterialApp(debugShowCheckedModeBanner: false, title: 'Fitting', locale: context.locale, supportedLocales: context.supportedLocales, localizationsDelegates: context.localizationDelegates, theme: fittingTheme(context.locale), home: session == null ? const LoginScreen() : const UserShell());
  }
}
