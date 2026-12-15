import 'package:flutter/material.dart';
import 'api.dart';
import 'screens/login.dart';
import 'screens/shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.loadToken();
  runApp(const CashkadaApp());
}

class CashkadaApp extends StatelessWidget {
  const CashkadaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'cashkada',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          scaffoldBackgroundColor: background,
        ),
        home: Api.token == null ? const LoginScreen() : const Shell(),
      );
}
