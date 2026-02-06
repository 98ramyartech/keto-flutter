import 'package:cloud_firestore/cloud_firestore.dart'; // Persistence
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';

import 'models/models.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'firebase_options.dart';
import 'utils/responsive.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Allow runtime font fetching so GoogleFonts can download missing fonts when needed.
  GoogleFonts.config.allowRuntimeFetching = true;
  try {
    if (Firebase.apps.isEmpty) {
      if (kIsWeb) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        await Firebase.initializeApp();
      }
    }
  } catch (e) {
    final msg = e.toString();
    if (msg.contains('duplicate-app') || msg.contains('core/duplicate-app')) {
      // Already initialized on the native side; safe to continue.
    } else {
      rethrow;
    }
  }

  // 100000x Speed: Offline Persistence
  // Keeps data cached so app loads instantly on next open
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const KetoApp());
}

class KetoApp extends StatelessWidget {
  const KetoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final appLocale = state.language == Language.ku
              ? const Locale('en')
              : state.locale;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'keto',
            theme: KetoTheme.buildTheme(),
            locale: appLocale,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final textScale = Responsive.textScaleForWidth(
                media.size.width,
                height: media.size.height,
              );
              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(textScale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
              Locale('fa'),
              Locale('ku'),
            ],
            localeResolutionCallback: (locale, supported) {
              // Flutter's built-in localizations don't ship with Kurdish; fall back to English.
              if (locale == null) return const Locale('en');
              final code = locale.languageCode;
              if (supported.any(
                (l) => l.languageCode == code && l.languageCode != 'ku',
              )) {
                return supported.firstWhere((l) => l.languageCode == code);
              }
              if (code == 'ku') return const Locale('en');
              return const Locale('en');
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
