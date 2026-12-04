import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _mode = ThemeMode.light;

  ThemeData _theme(Brightness brightness) => ThemeData(
    brightness: brightness,
    colorSchemeSeed: brightness == Brightness.dark
        ? const Color(0xffbaff00)
        : const Color(0xff819ec7),
    fontFamily: 'Plus Jakarta Sans',
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'U StoreIt',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeMode: _mode,
    home: HomeScreen(
      themeMode: _mode,
      onThemeChanged: (mode) => setState(() => _mode = mode),
    ),
  );
}
