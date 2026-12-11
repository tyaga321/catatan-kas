import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/models.dart';

class KategoriScreen extends StatefulWidget {
  const KategoriScreen({super.key});

  @override
  State<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends State<KategoriScreen>
    with SingleTickerProviderStateMixin {
  final _db = AppDatabase.instance;
  late final TabController _tab = TabController(length: 2, vsync: this);
  List<Kategori> _semua = [];

  static const _urutanTab = [Jenis.keluar, Jenis.masuk];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final k = await _db.semuaKategori();
    if (mounted) setState(() => _semua = k);
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _form({Kategori? awal, required Jenis jenis}) async {
    final namaC = TextEditingController(text: awal?.nama ?? '');
    var ikon = awal?.ikon ?? 'lainnya';
    var warna = awal?.warna ?? daftarWarna.first;

    final hasil = await showDialog<Kategori>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final cs = Theme.of(ctx).colorScheme;
          return AlertDialog(
            title: Text(awal == null ? 'Kategori ${jenis.label}' : 'Edit Kategori'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: namaC,
                      autofocus: awal == null,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nama'),
                    ),
                    const SizedBox(height: 16),
                    const Text('Ikon'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in daftarIkon.entries)
                          InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setD(() => ikon = e.key),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: ikon == e.key
                                  ? Color(warna)
                                  : cs.surfaceContainerHighest,
                              child: Icon(
                                e.value,
                                size: 20,
                                color: ikon == e.key
                                    ? Colors.white
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Warna'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in daftarWarna)
                          InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setD(() => warna = w),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Color(w),
                              child: warna == w
                                  ? const Icon(Icons.check,
                                      size: 18, color: Colors.white)
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  final nama = namaC.text.trim();
                  if (nama.isEmpty) return;
                  Navigator.pop(
                    ctx,
                    Kategori(
                      id: awal?.id,
                      nama: nama,
                      jenis: jenis,
                      ikon: ikon,
                      warna: warna,
                    ),
                  );
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );

    if (hasil == null) return;
    await _db.simpanKategori(hasil);
    _muat();
  }

  Future<void> _hapus(Kategori k) async {
    final dipakai = await _db.jumlahPemakaianKategori(k.id!);
    if (!mounted) return;
    if (dipakai > 0) {
      _pesan('"${k.nama}" dipakai di $dipakai transaksi, tidak bisa dihapus');
      return;
    }
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus "${k.nama}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    await _db.hapusKategori(k.id!);
    _muat();
  }

  Widget _daftar(Jenis jenis) {
    final list = _semua.where((k) => k.jenis == jenis).toList();
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final k = list[i];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: k.color.withAlpha(40),
            child: Icon(k.iconData, color: k.color),
          ),
          title: Text(k.nama),
          onTap: () => _form(awal: k, jenis: jenis),
          trailing: IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _hapus(k),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [Tab(text: 'Pengeluaran'), Tab(text: 'Pemasukan')],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah kategori',
        onPressed: () => _form(jenis: _urutanTab[_tab.index]),
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tab,
        children: [for (final j in _urutanTab) _daftar(j)],
      ),
    );
  }
}
