import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'theme/dark/mocha.dart';
import 'theme/light/latte.dart';
import 'theme/theme_notifier.dart';
import 'screens/shell_page.dart';
import 'demo/demo_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadSavedTheme();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, _) => MaterialApp(
        title: 'Scalar',
        debugShowCheckedModeBanner: false,
        // Keep a phone-sized layout when the demo is opened on a desktop browser
        builder: kDemo
            ? (context, child) => ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: child,
                    ),
                  ),
                )
            : null,
        theme:     AppTheme.from(Latte()),
        darkTheme: AppTheme.from(Mocha()),
        themeMode: mode,
        home: const ShellPage(),
      ),
    );
  }
}
