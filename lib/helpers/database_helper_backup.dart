
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  // ==========================================
  // 1. SINGLETON DATABASE
  // ==========================================

  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  static const int _databaseVersion = 4;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('smartkasir.db');

    return _database!;
  }

  // ==========================================
  // 2. INISIALISASI DATABASE
  // ==========================================

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;

      return await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: _databaseVersion,
          onConfigure: _onConfigureDB,
          onCreate: _createDB,
          onUpgrade: _onUpgradeDB,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final pathDB = join(dbPath, filePath);

      return await openDatabase(
        pathDB,
        version: _databaseVersion,
        onConfigure: _onConfigureDB,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }
  }

  Future<void> _onConfigureDB(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // ==========================================
  // 3. SEEDING PRODUK AWAL
  // ==========================================

  Future<void> _seedProdukAwal(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM produk'),
    ) ?? 0;

    if (count == 0) {
      for (final produk in produkAwalSQLite) {
        await db.insert(
          'produk',
          produk.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  // ==========================================
  // 4. MEMBUAT TABEL DATABASE BARU
  // ==========================================

  Future<void> _createDB(Database db, int version) async {

    // TABEL PRODUK
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    // TABEL KARYAWAN
    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    // TABEL PELANGGAN
    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT UNIQUE NOT NULL,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    // TABEL TRANSAKSI
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');

    // TABEL DETAIL TRANSAKSI
    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi(id)
          ON DELETE CASCADE,
        FOREIGN KEY (id_produk)
          REFERENCES produk(id)
          ON DELETE RESTRICT
      )
    ''');

    // DATA DUMMY PRODUK: 6 PRODUK DARI MODEL LAMA
    await _seedProdukAwal(db);

    // DATA DUMMY KARYAWAN: 2 ORANG
    await db.insert('karyawan', {
      'nama_karyawan': 'Ahmad Kasir',
      'pin': '1234',
      'peran': 'Kasir',
    });

    await db.insert('karyawan', {
      'nama_karyawan': 'Siti Supervisor',
      'pin': '8888',
      'peran': 'Manajer',
    });

    // DATA DUMMY PELANGGAN: 2 ORANG
    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-001',
      'nama_pelanggan': 'Warung Bu Siti',
      'nomor_wa': '081234567890',
      'alamat': 'Jl. Hasan Basri No. 12, Banjarmasin',
      'latitude': -3.298280,
      'longitude': 114.588820,
      'created_at': '2026-11-01 09:00:00',
    });

    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-002',
      'nama_pelanggan': 'Budi Santoso',
      'nomor_wa': '085712345678',
      'alamat': 'Jl. Kayu Tangi II No. 45, Banjarmasin',
      'latitude': -3.295410,
      'longitude': 114.582150,
      'created_at': '2026-11-02 10:30:00',
    });

    // DATA DUMMY TRANSAKSI
    await _seedTransaksiAwal(db);
  }

  // ==========================================
  // 5. SEEDING TRANSAKSI AWAL
  // ==========================================

  Future<void> _seedTransaksiAwal(Database db) async {
    final now = DateTime.now();

    final tglStr = now.toIso8601String();

    final dateCode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    // TRANSAKSI PERTAMA
    final idT1 = await db.insert('transaksi', {
      'nomor_faktur': 'INV-$dateCode-001',
      'tanggal_transaksi': tglStr,
      'id_karyawan': 1,
      'id_pelanggan': 1,
      'total_item': 2,
      'total_belanja': 33000,
      'nominal_bayar': 50000,
      'nominal_kembali': 17000,
      'metode_pembayaran': 'TUNAI',
      'status_transaksi': 'SELESAI',
    });

    await db.insert('detail_transaksi', {
      'id_transaksi': idT1,
      'id_produk': 1,
      'nama_produk': 'Kopi Susu Gula Aren 250ml',
      'harga_satuan': 18000,
      'jumlah_qty': 1,
      'subtotal': 18000,
    });

    await db.insert('detail_transaksi', {
      'id_transaksi': idT1,
      'id_produk': 2,
      'nama_produk': 'Roti Bakar Cokelat Keju',
      'harga_satuan': 15000,
      'jumlah_qty': 1,
      'subtotal': 15000,
    });

    // TRANSAKSI KEDUA
    final idT2 = await db.insert('transaksi', {
      'nomor_faktur': 'INV-$dateCode-002',
      'tanggal_transaksi': tglStr,
      'id_karyawan': 1,
      'id_pelanggan': 2,
      'total_item': 3,
      'total_belanja': 29000,
      'nominal_bayar': 30000,
      'nominal_kembali': 1000,
      'metode_pembayaran': 'TUNAI',
      'status_transaksi': 'SELESAI',
    });

    await db.insert('detail_transaksi', {
      'id_transaksi': idT2,
      'id_produk': 4,
      'nama_produk': 'Air Mineral 600ml',
      'harga_satuan': 5000,
      'jumlah_qty': 1,
      'subtotal': 5000,
    });

    await db.insert('detail_transaksi', {
      'id_transaksi': idT2,
      'id_produk': 5,
      'nama_produk': 'Keripik Kentang Balado 100g',
      'harga_satuan': 12000,
      'jumlah_qty': 2,
      'subtotal': 24000,
    });
  }

  // ==========================================
  // 6. MIGRASI DATABASE VERSI 1 SAMPAI 4
  // ==========================================

  Future<void> _onUpgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {

    // Pastikan tabel produk tersedia
    await db.execute('''
      CREATE TABLE IF NOT EXISTS produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await _seedProdukAwal(db);

    // MIGRASI VERSI 2: KARYAWAN
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS karyawan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_karyawan TEXT NOT NULL,
          pin TEXT NOT NULL,
          peran TEXT NOT NULL
        )
      ''');

      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM karyawan'),
      ) ?? 0;

      if (count == 0) {
        await db.insert('karyawan', {
          'nama_karyawan': 'Ahmad Kasir',
          'pin': '1234',
          'peran': 'Kasir',
        });

        await db.insert('karyawan', {
          'nama_karyawan': 'Siti Supervisor',
          'pin': '8888',
          'peran': 'Manajer',
        });
      }
    }

    // MIGRASI VERSI 3: PELANGGAN
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS pelanggan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          kode_pelanggan TEXT UNIQUE NOT NULL,
          nama_pelanggan TEXT NOT NULL,
          nomor_wa TEXT NOT NULL,
          alamat TEXT NOT NULL,
          latitude REAL,
          longitude REAL,
          created_at TEXT NOT NULL
        )
      ''');

      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
      ) ?? 0;

      if (count == 0) {
        await db.insert('pelanggan', {
          'kode_pelanggan': 'CUST-001',
          'nama_pelanggan': 'Warung Bu Siti',
          'nomor_wa': '081234567890',
          'alamat': 'Jl. Hasan Basri No. 12, Banjarmasin',
          'latitude': -3.298280,
          'longitude': 114.588820,
          'created_at': '2026-11-01 09:00:00',
        });

        await db.insert('pelanggan', {
          'kode_pelanggan': 'CUST-002',
          'nama_pelanggan': 'Budi Santoso',
          'nomor_wa': '085712345678',
          'alamat': 'Jl. Kayu Tangi II No. 45, Banjarmasin',
          'latitude': -3.295410,
          'longitude': 114.582150,
          'created_at': '2026-11-02 10:30:00',
        });
      }
    }

    // MIGRASI VERSI 4: TRANSAKSI DAN DETAIL TRANSAKSI
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS transaksi (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nomor_faktur TEXT UNIQUE NOT NULL,
          tanggal_transaksi TEXT NOT NULL,
          id_karyawan INTEGER NOT NULL,
          id_pelanggan INTEGER,
          total_item INTEGER NOT NULL,
          total_belanja REAL NOT NULL,
          nominal_bayar REAL NOT NULL,
          nominal_kembali REAL NOT NULL,
          metode_pembayaran TEXT NOT NULL,
          status_transaksi TEXT DEFAULT 'SELESAI'
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS detail_transaksi (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          id_transaksi INTEGER NOT NULL,
          id_produk INTEGER NOT NULL,
          nama_produk TEXT NOT NULL,
          harga_satuan REAL NOT NULL,
          jumlah_qty INTEGER NOT NULL,
          subtotal REAL NOT NULL,
          FOREIGN KEY (id_transaksi)
            REFERENCES transaksi(id)
            ON DELETE CASCADE,
          FOREIGN KEY (id_produk)
            REFERENCES produk(id)
            ON DELETE RESTRICT
        )
      ''');

      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM transaksi'),
      ) ?? 0;

      if (count == 0) {
        await _seedTransaksiAwal(db);
      }
    }
  }

  // ==========================================
  // 7. MENYIMPAN TRANSAKSI (ACID)
  // ==========================================

  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await instance.database;

    return await db.transaction<int>((txn) async {

      // Simpan transaksi utama
      final idTransaksi = await txn.insert(
        'transaksi',
        transaksi.toMap(),
      );

      // Simpan detail dan kurangi stok
      for (final item in details) {

        if (item.jumlahQty <= 0) {
          throw Exception('Jumlah barang tidak valid');
        }

        final detail = DetailTransaksi(
          idTransaksi: idTransaksi,
          idProduk: item.idProduk,
          namaProduk: item.namaProduk,
          hargaSatuan: item.hargaSatuan,
          jumlahQty: item.jumlahQty,
          subtotal: item.subtotal,
        );

        await txn.insert(
          'detail_transaksi',
          detail.toMap(),
        );

        // Potong stok hanya jika stok mencukupi
        final updated = await txn.rawUpdate(
          '''
          UPDATE produk
          SET stok = stok - ?
          WHERE id = ? AND stok >= ?
          ''',
          [
            item.jumlahQty,
            item.idProduk,
            item.jumlahQty,
          ],
        );

        if (updated == 0) {
          throw Exception(
            'Stok ${item.namaProduk} tidak mencukupi',
          );
        }
      }

      return idTransaksi;
    });
  }

  // ==========================================
  // 8. RIWAYAT TRANSAKSI
  // ==========================================

  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await instance.database;

    final result = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k
        ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p
        ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');

    return result
        .map((json) => Transaksi.fromMap(json))
        .toList();
  }

  Future<List<DetailTransaksi>> getDetailTransaksi(
    int idTransaksi,
  ) async {
    final db = await instance.database;

    final result = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );

    return result
        .map((json) => DetailTransaksi.fromMap(json))
        .toList();
  }

  // ==========================================
  // 9. LAPORAN OMZET HARIAN
  // ==========================================

  Future<Map<String, dynamic>>
      getRingkasanOmzetHariIni() async {

    final db = await instance.database;

    final now = DateTime.now();

    final todayPrefix =
        '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
    ''', ['$todayPrefix%']);

    return {
      'total_omzet':
          (result.first['total_omzet'] as num).toDouble(),
      'total_transaksi':
          result.first['total_transaksi'] as int,
      'total_item_terjual':
          result.first['total_item_terjual'] as int,
    };
  }

  // ==========================================
  // 10. NOMOR FAKTUR OTOMATIS
  // ==========================================

  Future<String> generateNomorFaktur() async {
    final db = await instance.database;

    final now = DateTime.now();

    final dateCode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery('''
      SELECT COUNT(*) AS count_today
      FROM transaksi
      WHERE nomor_faktur LIKE ?
    ''', ['INV-$dateCode-%']);

    final count =
        (result.first['count_today'] as int? ?? 0) + 1;

    return 'INV-$dateCode-${count.toString().padLeft(3, '0')}';
  }

  // ==========================================
  // 11. CRUD PRODUK (MINGGU 11)
  // ==========================================

  Future<int> insertProduk(Produk produk) async {
    final db = await instance.database;

    return await db.insert(
      'produk',
      produk.toMap(),
    );
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;

    final result = await db.query(
      'produk',
      orderBy: 'id DESC',
    );

    return result
        .map((json) => Produk.fromMap(json))
        .toList();
  }

  Future<List<Produk>> getProdukByKategori(
    String kategori,
  ) async {
    final db = await instance.database;

    if (kategori == 'Semua') {
      return await getAllProduk();
    }

    final result = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'id DESC',
    );

    return result
        .map((json) => Produk.fromMap(json))
        .toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await instance.database;

    final result = await db.query(
      'produk',
      where: 'nama_produk LIKE ? OR kode_produk LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );

    return result
        .map((json) => Produk.fromMap(json))
        .toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;

    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await instance.database;

    return await db.delete(
      'produk',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // 12. CRUD KARYAWAN (MINGGU 12)
  // ==========================================

  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await instance.database;

    return await db.insert(
      'karyawan',
      karyawan.toMap(),
    );
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await instance.database;

    final result = await db.query(
      'karyawan',
      orderBy: 'id ASC',
    );

    return result
        .map((json) => Karyawan.fromMap(json))
        .toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await instance.database;

    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await instance.database;

    return await db.delete(
      'karyawan',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // 13. CRUD PELANGGAN (MINGGU 13)
  // ==========================================

  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;

    return await db.insert(
      'pelanggan',
      pelanggan.toMap(),
    );
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;

    final result = await db.query(
      'pelanggan',
      orderBy: 'id DESC',
    );

    return result
        .map((json) => Pelanggan.fromMap(json))
        .toList();
  }

  Future<List<Pelanggan>> searchPelanggan(
    String keyword,
  ) async {
    final db = await instance.database;

    final result = await db.query(
      'pelanggan',
      where: '''
        nama_pelanggan LIKE ?
        OR nomor_wa LIKE ?
        OR kode_pelanggan LIKE ?
      ''',
      whereArgs: [
        '%$keyword%',
        '%$keyword%',
        '%$keyword%',
      ],
      orderBy: 'id DESC',
    );

    return result
        .map((json) => Pelanggan.fromMap(json))
        .toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;

    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;

    return await db.delete(
      'pelanggan',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getJumlahPelanggan() async {
    final db = await instance.database;

    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM pelanggan',
      ),
    ) ?? 0;

    return count;
  }
}
