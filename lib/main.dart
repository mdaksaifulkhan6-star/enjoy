import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/l10n/app_strings.dart';
import 'core/services/admob_service.dart';
import 'core/services/error_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Launch-পূর্ববর্তী init — Dart-level crash হলে কারণ স্ক্রিনে দেখাও
  try {
    await dotenv.load(fileName: '.env');
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    ErrorReporter.init();
    await AppStrings.load();
  } catch (e, st) {
    runApp(CrashApp(
        error: '$e\n\n${st.toString().split('\n').take(8).join('\n')}'));
    return;
  }

  // ⭐ AdMob init — guard-সহ; manifest-এ App ID থাকলেও fail করলে crash না
  unawaited(AdmobService.init().catchError((_) {}));

  runZonedGuarded(
    () => runApp(const EnjoyApp()),
    (e, st) => runApp(CrashApp(error: '$e\n\n$st')),
  );
}

/// Diagnostic screen — crash হলে কারণ লাল অক্ষরে দেখায়
class CrashApp extends StatelessWidget {
  final String error;
  const CrashApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: SingleChildScrollView(
                  child: Text(
                    '⚠️ CRASH:\n\n$error',
                    style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                        fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}