import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/strings.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // The board is laid out as a wide line of tiles, so the game is portrait.
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: TableColors.feltDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const DominoApp());
}

class DominoApp extends StatefulWidget {
  const DominoApp({super.key, this.initialLanguage});

  /// Overrides the device locale. Tests pin this; the app leaves it null and
  /// follows whatever language the phone is set to.
  final AppLanguage? initialLanguage;

  @override
  State<DominoApp> createState() => _DominoAppState();
}

class _DominoAppState extends State<DominoApp> {
  AppLanguage? _language;

  AppLanguage get _effective =>
      _language ?? widget.initialLanguage ?? _fromDevice();

  /// Arabic phones open in Arabic; everything else opens in English.
  AppLanguage _fromDevice() {
    final locales = WidgetsBinding.instance.platformDispatcher.locales;
    final code = locales.isNotEmpty ? locales.first.languageCode : 'en';
    return code == 'ar' ? AppLanguage.ar : AppLanguage.en;
  }

  @override
  Widget build(BuildContext context) {
    final language = _effective;

    return LanguageScope(
      language: language,
      setLanguage: (next) => setState(() => _language = next),
      child: MaterialApp(
        title: 'Domino',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: language.locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeScreen(),
      ),
    );
  }
}
