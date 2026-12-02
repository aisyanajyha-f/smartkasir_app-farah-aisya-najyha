
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper_backup.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState
    extends State<RiwayatTransaksiPage> {

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;

  @override
  void initState() {
    super.initState();
    _muatDataRiwayat();
  }

  void _muatDataRiwayat() {
    _transaksiFuture =
        DatabaseHelper.instance.getAllTransaksi();

    _omzetFuture =
        DatabaseHelper.instance.getRingkasanOmzetHariIni();
  }

  String _formatTanggal(String tanggal) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm')
          .format(DateTime.parse(tanggal));
    } catch (_) {
      return tanggal;
    }
  }

  void _tampilkanDetailTransaksi(Transaksi trx) async {
    final details =
        await DatabaseHelper.instance.getDetailTransaksi(
      trx.id!,
    );

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(trx.nomorFaktur),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tanggal: ${_formatTanggal(trx.tanggalTransaksi)}'),
                Text('Kasir: ${trx.namaKaryawan ?? "Kasir"}'),
                Text('Pelanggan: ${trx.namaPelanggan ?? "Umum"}'),
                Text('Metode: ${trx.metodePembayaran}'),
                const Divider(),
                const Text(
                  'Rincian Belanja:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ...details.map((item) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.namaProduk),
                    subtitle: Text(
                      '${_currency.format(item.hargaSatuan)} x ${item.jumlahQty}',
                    ),
                    trailing: Text(
                      _currency.format(item.subtotal),
                    ),
                  );
                }),
                const Divider(),
                Text(
                  'Total: ${_currency.format(trx.totalBelanja)}',
                ),
                Text(
                  'Bayar: ${_currency.format(trx.nominalBayar)}',
                ),
                Text(
                  'Kembali: ${_currency.format(trx.nominalKembali)}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Penjualan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _muatDataRiwayat();
              });
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _muatDataRiwayat();
          });
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FutureBuilder<Map<String, dynamic>>(
              future: _omzetFuture,
              builder: (context, snapshot) {
                final data = snapshot.data ?? {};

                final omzet = data['total_omzet'] ?? 0;
                final transaksi =
                    data['total_transaksi'] ?? 0;
                final item =
                    data['total_item_terjual'] ?? 0;

                return Card(
                  color: const Color(0xFF1E3A8A),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Omzet Penjualan Hari Ini',
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _currency.format(omzet),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(color: Colors.white),
                        Text(
                          'Total Transaksi: $transaksi',
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Produk Terjual: $item',
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Daftar Faktur Transaksi',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Transaksi>>(
              future: _transaksiFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Error: ${snapshot.error}');
                }

                final daftar = snapshot.data ?? [];

                if (daftar.isEmpty) {
                  return const Text(
                    'Belum ada transaksi.',
                  );
                }

                return Column(
                  children: daftar.map((trx) {
                    return Card(
                      child: ListTile(
                        onTap: () =>
                            _tampilkanDetailTransaksi(trx),
                        title: Text(trx.nomorFaktur),
                        subtitle: Text(
                          '${_formatTanggal(trx.tanggalTransaksi)}\n'
                          'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                        ),
                        trailing: Text(
                          _currency.format(trx.totalBelanja),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
