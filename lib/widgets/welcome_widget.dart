// lib/widgets/welcome_widget.dart
import 'package:flutter/material.dart';
import 'choice_widget.dart';

class WelcomeWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Welcome to Naxasp', style: TextStyle(fontSize: 24)),
          SizedBox(height: 20),
          ElevatedButton(onPressed: (){
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ChoiceWidget()));
          }, child: Text('Continue'))
        ]),
      ),
    );
  }
}
