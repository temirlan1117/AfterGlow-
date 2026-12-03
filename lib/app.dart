import 'package:flutter/material.dart';

class AfterGlowApp extends StatelessWidget {
  const AfterGlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'AfterGlow',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('AfterGlow'),
                SizedBox(height: 8),
                Text('Планировщик фотопрогулок на закате'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
