// lib/widgets/sign_in_widget.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'new_login_widget.dart';
import 'home_page_widget.dart';
import 'password_change.dart';

class SignInWidget extends StatefulWidget {
  @override
  _SignInWidgetState createState() => _SignInWidgetState();
}

class _SignInWidgetState extends State<SignInWidget> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? usernameForVerification;

  void _doSignIn() async {
    setState(() => _loading = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    try {
      await auth.signIn(_username.text.trim(), _password.text.trim());
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => HomePageWidget()));
    } catch (e) {
      if (e is Map && e['need_verification'] == true) {
        // go to new device verification screen
        usernameForVerification = _username.text.trim();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewLoginWidget(username: usernameForVerification!)));
      } else {
        final msg = (e is String) ? e : 'Sign-in failed';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: _username, decoration: InputDecoration(labelText: 'Username')),
          TextField(controller: _password, decoration: InputDecoration(labelText: 'Password'), obscureText: true),
          SizedBox(height: 12),
          ElevatedButton(onPressed: _loading ? null : _doSignIn, child: Text(_loading ? 'Signing...' : 'Sign In')),
          SizedBox(height: 8),
          TextButton(onPressed: ()=> Navigator.of(context).push(MaterialPageRoute(builder: (_) => PasswordChangeWidget())), child: Text('Forgot password?')),
        ]),
      ),
    );
  }
}
