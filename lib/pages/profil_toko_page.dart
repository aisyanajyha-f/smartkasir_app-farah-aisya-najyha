import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/database_helper_backup.dart';

class ProfilTokoPage extends StatefulWidget {
  const ProfilTokoPage({super.key});

  @override
  State<ProfilTokoPage> createState() => _ProfilTokoPageState();
}

class _ProfilTokoPageState extends State<ProfilTokoPage> {
  // Sesuaikan controller & field lain sesuai file profil_toko_page.dart Anda
  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  final _noWaController = TextEditingController();
  final _footerController = TextEditingController();

  String _activeCashierName = 'Belum Ditentukan';
  int _jumlahPelanggan = 0;

  @override
  void initState() {
    super.initState();
    _muatProfilToko();
  }

  @override
  void dispose() {
    _namaTokoController.dispose();
    _alamatController.dispose();
    _noWaController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  Future<void> _muatProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    // Perbaikan utama: ganti countPelanggan() menjadi getJumlahPelanggan()
    final totalPelanggan = await DatabaseHelper.instance.getJumlahPelanggan();
    if (!mounted) return;
    setState(() {
      _jumlahPelanggan = totalPelanggan;
      _activeCashierName =
          prefs.getString('nama_kasir_aktif') ?? 'Belum Ditentukan';
      _namaTokoController.text =
          prefs.getString('nama_toko') ?? 'SmartKasir Poliban';
      _alamatController.text = prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin';
      _noWaController.text = prefs.getString('no_wa') ?? '081234567890';
      _footerController.text =
          prefs.getString('footer_struk') ?? 'Terima kasih telah berbelanja!';
    });
  }

  @override
  Widget build(BuildContext context) {
    // Pertahankan struktur UI/form profil toko yang sudah Anda buat sebelumnya
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Toko')),
      body: Center(
        child: Text(
          'Kasir: $_activeCashierName • Pelanggan: $_jumlahPelanggan',
        ),
      ),
    );
  }
}
