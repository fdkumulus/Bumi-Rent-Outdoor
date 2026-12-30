import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'halaman/masuk/gerbang_auth.dart';
import 'pengaturan/konstanta.dart';

// Aplikasi mulai dari sini.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Menyambungkan aplikasi ke Supabase online
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);

  runApp(const AplikasiBumiStaf());
}

class AplikasiBumiStaf extends StatelessWidget {
  const AplikasiBumiStaf({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bumi Rent Outdoor - Staff',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: warnaHijau),
        scaffoldBackgroundColor: warnaLatar,
        appBarTheme: const AppBarTheme(
          backgroundColor: warnaLatar,
          surfaceTintColor: warnaLatar,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: warnaHijau,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
      ),
      home: const GerbangAuth(),
    );
  }
}
