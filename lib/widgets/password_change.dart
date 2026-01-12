// lib/widgets/password_change.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'password_reset_verify.dart';

class PasswordChangeWidget extends StatefulWidget {
  @override
  _PasswordChangeWidgetState createState() => _PasswordChangeWidgetState();
}

class _PasswordChangeWidgetState extends State<PasswordChangeWidget> {
  final _email = TextEditingController();
  bool _loading = false;

  void _request() async {
    setState(()=>_loading=true);
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.requestPasswordReset(_email.text.trim());
    setState(()=>_loading=false);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PasswordResetVerifyWidget(email: _email.text.trim())));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Password reset')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      TextField(controller: _email, decoration: InputDecoration(labelText:'Email')),
      SizedBox(height:12),
      ElevatedButton(onPressed: _loading?null:_request, child: Text('Send code'))
    ])));
  }
}
