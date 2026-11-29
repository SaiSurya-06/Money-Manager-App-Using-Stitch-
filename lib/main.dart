import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/config/app_environment.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppEnvironment.current = AppEnvironment.dev();
  runApp(
    const ProviderScope(
      child: MoneyManagerApp(),
    ),
  );
}
