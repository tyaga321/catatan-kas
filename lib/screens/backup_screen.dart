import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/database.dart';
import '../data/models.dart';
import '../utils/format.dart';

class BackupScreen extends StatefulWidget {
  final DateTime bulan;

  const BackupScreen({super.key, required this.bulan});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _db = AppDatabase.instance;
  bool _sibuk = false;

  void _pesan(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _jalankan(Future<void> Function() aksi) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      await aksi();
    } catch (e) {
      if (mounted) _pesan('Gagal: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<File> _tulisFile(String nama, String isi) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, nama));
    await file.writeAsString(isi, flush: true);
    return file;
  }

  String _sel(Object? nilai) {
    final s = '${nilai ?? ''}';
    return s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  Future<void> _exportCsv({required bool semua}) async {
    final kategori = {for (final k in await _db.semuaKategori()) k.id!: k};
    final b = widget.bulan;
    final list = semua
        ? await _db.semuaTransaksi()
        : (await _db.transaksiAntara(b, DateTime(b.year, b.month + 1)))
            .reversed
            .toList();

    if (list.isEmpty) {
      if (mounted) _pesan('Belum ada transaksi untuk diexport');
      return;
    }

    // BOM supaya Excel membaca UTF-8 dengan benar.
    final csv = StringBuffer('﻿')
      ..writeln('Tanggal,Jenis,Kategori,Jumlah,Catatan');
    final fmt = DateFormat('yyyy-MM-dd HH:mm');
    for (final t in list) {
      csv.writeln([
        fmt.format(t.tanggal),
        t.jenis.label,
        kategori[t.kategoriId]?.nama ?? '-',
        t.jenis == Jenis.masuk ? t.jumlah : -t.jumlah,
        t.catatan,
      ].map(_sel).join(','));
    }

    final nama = semua
        ? 'catatan_kas_semua.csv'
        : 'catatan_kas_${DateFormat('yyyy_MM').format(b)}.csv';
    final file = await _tulisFile(nama, csv.toString());
    await Share.shareXFiles([XFile(file.path, mimeType: 'text/csv')],
        subject: nama);
  }

  Future<void> _backup() async {
    final data = await _db.eksporData();
    final nama =
        'backup_catatan_kas_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json';
    final file =
        await _tulisFile(nama, const JsonEncoder.withIndent('  ').convert(data));
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/json')],
        subject: nama);
  }

  Future<void> _restore() async {
    final hasil = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (hasil == null || hasil.files.isEmpty) return;
    final f = hasil.files.single;
    final bytes = f.bytes ?? await File(f.path!).readAsBytes();

    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      if (mounted) _pesan('File tidak valid. Pilih file backup .json');
      return;
    }
    final jumlahTrx = (data['transaksi'] as List?)?.length ?? 0;

    if (!mounted) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan backup?'),
        content: Text(
            'Semua data sekarang akan DIGANTI dengan isi backup '
            '(${ribuan(jumlahTrx)} transaksi). Lanjutkan?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Pulihkan')),
        ],
      ),
    );
    if (yakin != true) return;

    await _db.imporData(data);
    if (mounted) _pesan('Backup berhasil dipulihkan');
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget judul(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
          child: Text(t, style: tt.titleSmall),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Export & Backup')),
      body: AbsorbPointer(
        absorbing: _sibuk,
        child: ListView(
          children: [
            if (_sibuk) const LinearProgressIndicator(),
            judul('Export ke CSV (Excel / Google Sheets)'),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: Text('Bulan ${namaBulan(widget.bulan)}'),
              subtitle: const Text('Transaksi bulan yang sedang dibuka'),
              onTap: () => _jalankan(() => _exportCsv(semua: false)),
            ),
            ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('Semua transaksi'),
              onTap: () => _jalankan(() => _exportCsv(semua: true)),
            ),
            judul('Backup & Pulihkan'),
            ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: const Text('Buat backup'),
              subtitle: const Text(
                  'Simpan file .json ke Google Drive, WhatsApp, atau folder HP'),
              onTap: () => _jalankan(_backup),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Pulihkan dari backup'),
              subtitle: const Text('Pilih file .json hasil backup'),
              onTap: () => _jalankan(_restore),
            ),
          ],
        ),
      ),
    );
  }
}
