// lib/widgets/password_reset_verify.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'new_password.dart';

class PasswordResetVerifyWidget extends StatefulWidget {
  final String email;
  PasswordResetVerifyWidget({required this.email});
  @override
  _PasswordResetVerifyWidgetState createState() => _PasswordResetVerifyWidgetState();
}

class _PasswordResetVerifyWidgetState extends State<PasswordResetVerifyWidget> {
  final _code = TextEditingController();
  bool _loading = false;

  void _verify() async {
    setState(()=>_loading=true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final ok = await auth.verifyPasswordResetCode(widget.email, _code.text.trim());
    setState(()=>_loading=false);
    if (ok) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewPasswordWidget(email: widget.email)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invalid code')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Verify code')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      TextField(controller: _code, decoration: InputDecoration(labelText:'Code')),
      SizedBox(height:12),
      ElevatedButton(onPressed:_loading?null:_verify, child: Text('Verify'))
    ])));
  }
}
