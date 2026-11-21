import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/l10n/app_strings.dart';
import 'core/services/error_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Secure configuration (.env file — never hardcoded)
  await dotenv.load(fileName: '.env');

  // Supabase Initialization
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );

  // App Doctor — Error Intelligence
  ErrorReporter.init();

  // ★ Phase 01 (Updated Plan): Language — default English, saved preference load
  await AppStrings.load();

  runApp(const EnjoyApp());
}