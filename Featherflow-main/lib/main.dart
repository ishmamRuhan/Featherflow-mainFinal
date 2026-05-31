import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/language_notifier.dart';
import 'core/router/app_router.dart';
import 'core/services/api_service.dart';
import 'core/theme/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase disabled for local QA testing
  // await Firebase.initializeApp();
  // NotificationService.getFCMToken().then((token) {
  //   if (token != null) NotificationService.uploadToken(token);
  // });
  runApp(const FeatherflowApp());
}

class FeatherflowApp extends StatelessWidget {
  const FeatherflowApp({super.key});
  static final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    ApiService.configure(
      messengerKey: _messengerKey,
      onUnauthorized: () => appRouter.go(AppRoutes.login),
    );
    // NotificationService.setupForegroundHandler(_messengerKey);
    return ListenableBuilder(
      listenable: LanguageNotifier.instance,
      builder: (_, __) => MaterialApp.router(
        title: 'Featherflow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        routerConfig: appRouter,
        scaffoldMessengerKey: _messengerKey,
        locale: LanguageNotifier.instance.locale,
        supportedLocales: const [Locale('en'), Locale('bn')],
        localizationsDelegates: const [
          AppLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
