import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/data/database/database_helper.dart';
import 'package:ceptevar/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await DatabaseHelper.instance.database;
    await LanguageService.initialize();
  } catch (error) {
    debugPrint('Uygulama baslatma hatasi: $error');
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final VoidCallback _languageListener;

  @override
  void initState() {
    super.initState();
    _languageListener = () {
      if (mounted) setState(() {});
    };
    LanguageService.addListener(_languageListener);
  }

  @override
  void dispose() {
    LanguageService.removeListener(_languageListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = _getCurrentLocale();
    final isRtl = currentLocale.languageCode == 'ar';

    return MaterialApp.router(
      title: 'CepteVar',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1877F2)),
        useMaterial3: true,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('ar', 'SA'),
        Locale('en', 'US'),
      ],
      locale: currentLocale,
      builder: (context, child) {
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        );
      },
    );
  }

  Locale _getCurrentLocale() {
    switch (LanguageService.currentLanguageCode) {
      case 'ar':
        return const Locale('ar', 'SA');
      case 'en':
        return const Locale('en', 'US');
      case 'tr':
      default:
        return const Locale('tr', 'TR');
    }
  }
}
