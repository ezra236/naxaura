// lib/widgets/new_login_widget.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'home_page_widget.dart';

class NewLoginWidget extends StatefulWidget {
  final String username;
  NewLoginWidget({required this.username});
  @override
  _NewLoginWidgetState createState() => _NewLoginWidgetState();
}

class _NewLoginWidgetState extends State<NewLoginWidget> {
  final _code = TextEditingController();
  bool _loading = false;

  void _verify() async {
    setState(()=>_loading=true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final ok = await auth.verifyNewDevice(widget.username, _code.text.trim());
    setState(()=>_loading=false);
    if (ok) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => HomePageWidget()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invalid code')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Verify new device')), body: Padding(
      padding: EdgeInsets.all(16),
      child: Column(children: [
        Text('Enter the verification code sent to your email'),
        TextField(controller: _code, decoration: InputDecoration(labelText: 'Code')),
        SizedBox(height: 12),
        ElevatedButton(onPressed: _loading ? null : _verify, child: Text('Verify'))
      ]),
    ));
  }
}
