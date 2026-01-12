// lib/widgets/new_password.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'sign_in_widget.dart';

class NewPasswordWidget extends StatefulWidget {
  final String email;
  NewPasswordWidget({required this.email});
  @override
  _NewPasswordWidgetState createState() => _NewPasswordWidgetState();
}

class _NewPasswordWidgetState extends State<NewPasswordWidget> {
  final _password = TextEditingController();
  bool _loading = false;

  void _submit() async {
    setState(()=>_loading=true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final ok = await auth.confirmNewPassword(widget.email, _password.text);
    setState(()=>_loading=false);
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => SignInWidget()), (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('New Password')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      TextField(controller: _password, decoration: InputDecoration(labelText:'New password'), obscureText: true),
      SizedBox(height:12),
      ElevatedButton(onPressed:_loading?null:_submit, child: Text('Set password'))
    ])));
  }
}
