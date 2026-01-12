// lib/widgets/home_page_widget.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'sign_in_widget.dart';

class HomePageWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    return Scaffold(
      appBar: AppBar(title: Text('Home')),
      body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Welcome!'),
        SizedBox(height: 12),
        ElevatedButton(onPressed: () async {
          await auth.logoutServer();
          Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => SignInWidget()), (_) => false);
        }, child: Text('Logout')),
      ])),
    );
  }
}
