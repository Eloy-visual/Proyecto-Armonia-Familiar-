import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'loginscreen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://hilddbctzghmsrommqsi.supabase.co',
    publishableKey: 'sb_publishable_Fwng5QPzeX1bBURKZEssTg_UqL7FeTo',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Armonía Familiar',
      home: const LoginScreen(),
    );
  }
}
