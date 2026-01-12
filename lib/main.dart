// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'widgets/splash_screen_widget.dart';
import 'widgets/home_page_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  await authService.init(); // loads tokens
  runApp(MyApp(authService: authService));
}

class MyApp extends StatelessWidget {
  final AuthService authService;
  MyApp({required this.authService});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: authService,
      child: MaterialApp(
        title: 'Naxasp',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: SplashScreenWidget(),
        routes: {
          '/home': (_) => HomePageWidget(),
        },
      ),
    );
  }
}
