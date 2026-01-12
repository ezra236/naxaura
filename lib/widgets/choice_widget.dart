// lib/widgets/choice_widget.dart
import 'package:flutter/material.dart';
import 'sign_in_widget.dart';
import 'sign_up_widget.dart';

class ChoiceWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Column(mainAxisSize: MainAxisSize.min, children:[
        ElevatedButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_) => SignInWidget())), child: Text('Sign In')),
        SizedBox(height: 12),
        ElevatedButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_) => SignUpWidget())), child: Text('Sign Up')),
      ])),
    );
  }
}
