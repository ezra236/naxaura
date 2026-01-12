// lib/widgets/splash_screen_widget.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'welcome_widget.dart';
import 'choice_widget.dart';
import 'home_page_widget.dart';

class SplashScreenWidget extends StatefulWidget {
  @override
  _SplashScreenWidgetState createState() => _SplashScreenWidgetState();
}

class _SplashScreenWidgetState extends State<SplashScreenWidget> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_checkAuth);
  }

  void _checkAuth() async {
    final auth = Provider.of<AuthService>(context, listen: false);

    // auth.init() was called in main(); we trust auth.isAuthenticated
    await Future.delayed(const Duration(milliseconds: 300)); // small splash delay

    if (auth.isAuthenticated) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => HomePageWidget()));
      return;
    }

    // Use StorageService helpers to determine first-time launch
    final storage = auth.storage;
    final launched = await storage.hasLaunched();
    if (!launched) {
      await storage.setHasLaunched();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => WelcomeWidget()));
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ChoiceWidget()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
