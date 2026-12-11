import 'package:flutter/material.dart';

enum Jenis { masuk, keluar }

extension JenisLabel on Jenis {
  String get label => this == Jenis.masuk ? 'Pemasukan' : 'Pengeluaran';
}

Jenis jenisDari(String s) => s == 'masuk' ? Jenis.masuk : Jenis.keluar;

/// Ikon disimpan sebagai kunci teks (bukan codePoint) supaya
/// tree-shaking ikon saat build release tetap jalan.
const Map<String, IconData> daftarIkon = {
  'makan': Icons.restaurant,
  'kopi': Icons.local_cafe,
  'transport': Icons.directions_car,
  'bensin': Icons.local_gas_station,
  'belanja': Icons.shopping_bag,
  'tagihan': Icons.receipt_long,
  'listrik': Icons.bolt,
  'internet': Icons.wifi,
  'rumah': Icons.home,
  'kesehatan': Icons.local_hospital,
  'pendidikan': Icons.school,
  'hiburan': Icons.movie,
  'game': Icons.sports_esports,
  'hadiah': Icons.card_giftcard,
  'sedekah': Icons.volunteer_activism,
  'gaji': Icons.work,
  'bisnis': Icons.storefront,
  'investasi': Icons.trending_up,
  'crypto': Icons.currency_bitcoin,
  'tabungan': Icons.savings,
  'lainnya': Icons.more_horiz,
};

const List<int> daftarWarna = [
  0xFFE53935,
  0xFFF4511E,
  0xFFFB8C00,
  0xFFF9A825,
  0xFF43A047,
  0xFF00897B,
  0xFF039BE5,
  0xFF3949AB,
  0xFF8E24AA,
  0xFFD81B60,
  0xFF6D4C41,
  0xFF546E7A,
];

class Kategori {
  final int? id;
  final String nama;
  final Jenis jenis;
  final String ikon;
  final int warna;

  const Kategori({
    this.id,
    required this.nama,
    required this.jenis,
    required this.ikon,
    required this.warna,
  });

  IconData get iconData => daftarIkon[ikon] ?? Icons.label_outline;
  Color get color => Color(warna);

  Map<String, Object?> toMap() => {
        'id': id,
        'nama': nama,
        'jenis': jenis.name,
        'ikon': ikon,
        'warna': warna,
      };

  factory Kategori.fromMap(Map<String, Object?> m) => Kategori(
        id: m['id'] as int?,
        nama: m['nama'] as String,
        jenis: jenisDari(m['jenis'] as String),
        ikon: m['ikon'] as String,
        warna: m['warna'] as int,
      );
}

class Transaksi {
  final int? id;
  final Jenis jenis;
  final int jumlah; // dalam rupiah
  final int kategoriId;
  final String catatan;
  final DateTime tanggal;

  const Transaksi({
    this.id,
    required this.jenis,
    required this.jumlah,
    required this.kategoriId,
    required this.catatan,
    required this.tanggal,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'jenis': jenis.name,
        'jumlah': jumlah,
        'kategori_id': kategoriId,
        'catatan': catatan,
        'tanggal': tanggal.millisecondsSinceEpoch,
      };

  factory Transaksi.fromMap(Map<String, Object?> m) => Transaksi(
        id: m['id'] as int?,
        jenis: jenisDari(m['jenis'] as String),
        jumlah: m['jumlah'] as int,
        kategoriId: m['kategori_id'] as int,
        catatan: (m['catatan'] as String?) ?? '',
        tanggal: DateTime.fromMillisecondsSinceEpoch(m['tanggal'] as int),
      );
}
