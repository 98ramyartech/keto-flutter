import 'package:cloud_firestore/cloud_firestore.dart'; // Persistence
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'admin_shell.dart';
import 'firebase_options.dart';
import 'models/models.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'utils/responsive.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  try {
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } catch (_) {
        await Firebase.initializeApp();
      }
    }
  } catch (e) {
    final msg = e.toString();
    if (msg.contains('duplicate-app') || msg.contains('core/duplicate-app')) {
      // Already initialized; safe to continue.
    } else {
      rethrow;
    }
  }

  // 100000x Speed: Offline Persistence
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final appLocale = state.language == Language.ku
              ? const Locale('en')
              : state.locale;
          final textDirection = state.language.isRtl
              ? TextDirection.rtl
              : TextDirection.ltr;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'admin',
            theme: KetoTheme.buildTheme(),
            locale: appLocale,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final textScale = Responsive.textScaleForWidth(
                media.size.width,
                height: media.size.height,
              );
              return Directionality(
                textDirection: textDirection,
                child: MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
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
            home: const AdminShell(),
          );
        },
      ),
    );
  }
}
