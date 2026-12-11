import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

const _kategoriAwal = [
  Kategori(nama: 'Makan & Minum', jenis: Jenis.keluar, ikon: 'makan', warna: 0xFFF4511E),
  Kategori(nama: 'Transportasi', jenis: Jenis.keluar, ikon: 'transport', warna: 0xFF039BE5),
  Kategori(nama: 'Belanja', jenis: Jenis.keluar, ikon: 'belanja', warna: 0xFFD81B60),
  Kategori(nama: 'Tagihan', jenis: Jenis.keluar, ikon: 'tagihan', warna: 0xFF3949AB),
  Kategori(nama: 'Pulsa & Internet', jenis: Jenis.keluar, ikon: 'internet', warna: 0xFF00897B),
  Kategori(nama: 'Kesehatan', jenis: Jenis.keluar, ikon: 'kesehatan', warna: 0xFFE53935),
  Kategori(nama: 'Hiburan', jenis: Jenis.keluar, ikon: 'hiburan', warna: 0xFF8E24AA),
  Kategori(nama: 'Lainnya', jenis: Jenis.keluar, ikon: 'lainnya', warna: 0xFF546E7A),
  Kategori(nama: 'Gaji', jenis: Jenis.masuk, ikon: 'gaji', warna: 0xFF43A047),
  Kategori(nama: 'Bisnis', jenis: Jenis.masuk, ikon: 'bisnis', warna: 0xFF00897B),
  Kategori(nama: 'Investasi', jenis: Jenis.masuk, ikon: 'investasi', warna: 0xFFF9A825),
  Kategori(nama: 'Bonus', jenis: Jenis.masuk, ikon: 'hadiah', warna: 0xFFFB8C00),
  Kategori(nama: 'Lainnya', jenis: Jenis.masuk, ikon: 'lainnya', warna: 0xFF546E7A),
];

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Future<Database> get db async => _db ??= await _buka();

  Future<Database> _buka() async {
    final path = p.join(await getDatabasesPath(), 'catatan_kas.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE kategori(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nama TEXT NOT NULL,
            jenis TEXT NOT NULL,
            ikon TEXT NOT NULL,
            warna INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE transaksi(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            jenis TEXT NOT NULL,
            jumlah INTEGER NOT NULL,
            kategori_id INTEGER NOT NULL REFERENCES kategori(id),
            catatan TEXT,
            tanggal INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_transaksi_tanggal ON transaksi(tanggal)');
        for (final k in _kategoriAwal) {
          await db.insert('kategori', k.toMap());
        }
      },
    );
  }

  // ---------- Kategori ----------

  Future<List<Kategori>> semuaKategori() async {
    final rows = await (await db).query('kategori', orderBy: 'jenis, id');
    return rows.map(Kategori.fromMap).toList();
  }

  Future<void> simpanKategori(Kategori k) async {
    final d = await db;
    if (k.id == null) {
      await d.insert('kategori', k.toMap());
    } else {
      await d.update('kategori', k.toMap(), where: 'id = ?', whereArgs: [k.id]);
    }
  }

  Future<int> jumlahPemakaianKategori(int id) async {
    final r = await (await db)
        .rawQuery('SELECT COUNT(*) FROM transaksi WHERE kategori_id = ?', [id]);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<void> hapusKategori(int id) async {
    await (await db).delete('kategori', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Transaksi ----------

  /// Transaksi dengan tanggal di rentang [dari, sampai).
  Future<List<Transaksi>> transaksiAntara(DateTime dari, DateTime sampai) async {
    final rows = await (await db).query(
      'transaksi',
      where: 'tanggal >= ? AND tanggal < ?',
      whereArgs: [dari.millisecondsSinceEpoch, sampai.millisecondsSinceEpoch],
      orderBy: 'tanggal DESC, id DESC',
    );
    return rows.map(Transaksi.fromMap).toList();
  }

  Future<List<Transaksi>> semuaTransaksi() async {
    final rows = await (await db).query('transaksi', orderBy: 'tanggal ASC, id ASC');
    return rows.map(Transaksi.fromMap).toList();
  }

  Future<void> tambahTransaksi(Transaksi t) async {
    await (await db).insert('transaksi', t.toMap());
  }

  Future<void> ubahTransaksi(Transaksi t) async {
    await (await db)
        .update('transaksi', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> hapusTransaksi(int id) async {
    await (await db).delete('transaksi', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Backup / Restore ----------

  Future<Map<String, Object?>> eksporData() async {
    final d = await db;
    return {
      'app': 'catatan_kas',
      'versi': 1,
      'dibuat': DateTime.now().toIso8601String(),
      'kategori': await d.query('kategori'),
      'transaksi': await d.query('transaksi'),
    };
  }

  /// Mengganti SEMUA data dengan isi backup.
  Future<void> imporData(Map<String, dynamic> data) async {
    if (data['app'] != 'catatan_kas' ||
        data['kategori'] is! List ||
        data['transaksi'] is! List) {
      throw const FormatException('File bukan backup Catatan Kas');
    }
    final kategori = (data['kategori'] as List)
        .map((e) => Kategori.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final transaksi = (data['transaksi'] as List)
        .map((e) => Transaksi.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();

    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('transaksi');
      await txn.delete('kategori');
      for (final k in kategori) {
        await txn.insert('kategori', k.toMap());
      }
      for (final t in transaksi) {
        await txn.insert('transaksi', t.toMap());
      }
    });
  }
}
