import 'dart:async';
import 'package:flutter/material.dart';
import 'main_navigation_page.dart';

class SplashScreenPage extends StatefulWidget {
  const SplashScreenPage({super.key});

  @override
  State<SplashScreenPage> createState() => _SplashScreenPageState();
}

class _SplashScreenPageState extends State<SplashScreenPage> {
  int _durasiDetik = 10; // [TANTANGAN 2]: Mengubah durasi awal dari 5 menjadi 10 detik
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _mulaiHitungMundur();
  }

  void _mulaiHitungMundur() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_durasiDetik > 1) {
        setState(() {
          _durasiDetik--;
        });
      } else {
        _timer?.cancel();
        // Berpindah ke Halaman Utama tanpa bisa kembali ke Splash Screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationPage()),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBCFE8), // Pink Muda Soft
      body: Center(
         child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ikon Aplikasi dengan Latar Belakang Lingkaran Putih
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromARGB(255, 213, 34, 115).withValues(alpha: 0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                Icons.point_of_sale_rounded,
                size: 72,
                color: Color(0xFFDB2777),
              ),
            ),
            const SizedBox(height: 24),
            // Nama & Identitas Aplikasi
            const Text(
              'SmartKasir',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF831843),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Farah Aisya Najyha - E030424014',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF9D174D),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 36),
            // Indikator Loading & Teks Timer
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Color(0xFFDB2777),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Menyiapkan sistem SmartKasir ($_durasiDetik detik)...', // [TANTANGAN 2]: Teks keterangan baru
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF9D174D),
              ),
            ),
            const SizedBox(height: 40),
            const Text(
              'Versi 1.0.0 Modul Pertemuan 10',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFFBE185D),
              ),
            ),
          ],
        ),
      ),
    );
  }
}