// lib/widgets/sign_up_widget.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'sign_in_widget.dart';

class SignUpWidget extends StatefulWidget {
  @override
  _SignUpWidgetState createState() => _SignUpWidgetState();
}

class _SignUpWidgetState extends State<SignUpWidget> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  void _doSignUp() async {
    setState(()=>_loading=true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final ok = await auth.signUp({
      'username': _username.text.trim(),
      'email': _email.text.trim(),
      'password': _password.text,
    });
    setState(()=>_loading=false);
    if (ok) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SignInWidget()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Signup failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Sign Up')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      TextField(controller: _username, decoration: InputDecoration(labelText: 'Username')),
      TextField(controller: _email, decoration: InputDecoration(labelText: 'Email')),
      TextField(controller: _password, decoration: InputDecoration(labelText: 'Password'), obscureText: true),
      SizedBox(height: 12),
      ElevatedButton(onPressed: _loading ? null : _doSignUp, child: Text('Sign Up'))
    ])));
  }
}
