import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/theme/color_style.dart';
import 'package:flutter_movie_app/ui/screens/home_screen.dart';
import 'package:flutter_movie_app/ui/screens/login_screen.dart';
import 'package:flutter_movie_app/ui/screens/main_screen.dart';
import 'package:flutter_movie_app/ui/screens/profile_screen.dart';

/// Kelas `MyApp` adalah widget utama aplikasi yang mengonfigurasi
/// tema dan rute aplikasi serta menampilkan layar pertama.
/// Aplikasi ini menggunakan `MaterialApp` dengan tema dan rute terstruktur.
class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialRoute = AppRoutes.login});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:
          'Flutter Movie App', // Judul aplikasi yang ditampilkan di bar aplikasi
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple), // Menentukan tema warna aplikasi
        useMaterial3: true, // Mengaktifkan Material 3
        scaffoldBackgroundColor: ColorStyles
            .blackColors, // Mengatur latar belakang scaffold dengan warna gelap
      ),
      debugShowCheckedModeBanner: false, // Menonaktifkan banner debug
      initialRoute: initialRoute, // Menentukan rute awal aplikasi
      routes: {
        AppRoutes.login: (context) =>
            const LoginScreen(), // Rute menuju halaman login
        AppRoutes.main: (context) =>
            const MainScreen(), // Rute menuju halaman utama
        AppRoutes.home: (context) =>
            const HomeScreen(), // Rute menuju halaman beranda
        AppRoutes.profile: (context) =>
            const ProfileScreen(), // Rute menuju halaman profil
      },
    );
  }
}
