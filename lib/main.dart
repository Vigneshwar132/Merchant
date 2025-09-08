import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screen0.dart';
import 'merchant_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FacePe Merchant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
      ),
      // Start from the login screen
      home: const Screen0(),
      routes: {
        '/home': (_) => const MerchantHomeScreen(),
        '/login': (_) => const Screen0(),
      },
    );
  }
}
