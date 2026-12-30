import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'kitchen.dart';
import 'navigation.dart';
void main() async {
  // Initialize Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to our Firebase project
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Tinos',
        scaffoldBackgroundColor: Color(0xffF6F6EE),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xff183E2F),
          primary: Color(0xff183E2F),
        ),
      ),

      // Kitchen is accessed after login in the final project
      home: KitchenPage(),
    );
  }
}
