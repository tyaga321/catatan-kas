import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/models.dart';
import '../utils/format.dart';
import 'backup_screen.dart';
import 'form_transaksi_screen.dart';
import 'kategori_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = AppDatabase.instance;

  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  List<Transaksi> _list = [];
  Map<int, Kategori> _kategori = {};
  Jenis? _filter;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final kategori = await _db.semuaKategori();
    final list = await _db.transaksiAntara(
        _bulan, DateTime(_bulan.year, _bulan.month + 1));
    if (!mounted) return;
    setState(() {
      _kategori = {for (final k in kategori) k.id!: k};
      _list = list;
      _memuat = false;
    });
  }

  void _gantiBulan(int geser) {
    setState(() => _bulan = DateTime(_bulan.year, _bulan.month + geser));
    _muat();
  }

  Future<void> _bukaForm([Transaksi? t]) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormTransaksiScreen(transaksi: t)),
    );
    if (berubah == true) _muat();
  }

  Future<void> _bukaHalaman(Widget halaman) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));
    _muat();
  }

  Future<void> _hapus(Transaksi t) async {
    // Hapus dari list dulu supaya Dismissible langsung hilang dari tree.
    setState(() => _list.removeWhere((x) => x.id == t.id));
    await _db.hapusTransaksi(t.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Transaksi dihapus'),
        action: SnackBarAction(
          label: 'URUNGKAN',
          onPressed: () async {
            await _db.tambahTransaksi(t);
            _muat();
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final pemasukan = _list
        .where((t) => t.jenis == Jenis.masuk)
        .fold<int>(0, (a, t) => a + t.jumlah);
    final pengeluaran = _list
        .where((t) => t.jenis == Jenis.keluar)
        .fold<int>(0, (a, t) => a + t.jumlah);

    final tampil =
        _filter == null ? _list : _list.where((t) => t.jenis == _filter).toList();

    final perHari = <DateTime, List<Transaksi>>{};
    for (final t in tampil) {
      final hari = DateTime(t.tanggal.year, t.tanggal.month, t.tanggal.day);
      (perHari[hari] ??= []).add(t);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Kas'),
        actions: [
          IconButton(
            tooltip: 'Kategori',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => _bukaHalaman(const KategoriScreen()),
          ),
          IconButton(
            tooltip: 'Export & Backup',
            icon: const Icon(Icons.import_export),
            onPressed: () => _bukaHalaman(BackupScreen(bulan: _bulan)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Catat'),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  _PemilihBulan(
                    bulan: _bulan,
                    onSebelum: () => _gantiBulan(-1),
                    onSesudah: () => _gantiBulan(1),
                  ),
                  _KartuRingkasan(pemasukan: pemasukan, pengeluaran: pengeluaran),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final f in [null, Jenis.keluar, Jenis.masuk])
                          ChoiceChip(
                            label: Text(f == null ? 'Semua' : f.label),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  ),
                  if (tampil.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 56),
                          SizedBox(height: 12),
                          Text('Belum ada transaksi di bulan ini'),
                        ],
                      ),
                    ),
                  for (final hari in perHari.entries) ...[
                    _HeaderHari(tanggal: hari.key, transaksi: hari.value),
                    for (final t in hari.value)
                      Dismissible(
                        key: ValueKey(t.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: const Icon(Icons.delete_outline),
                        ),
                        onDismissed: (_) => _hapus(t),
                        child: _ItemTransaksi(
                          transaksi: t,
                          kategori: _kategori[t.kategoriId],
                          onTap: () => _bukaForm(t),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _PemilihBulan extends StatelessWidget {
  final DateTime bulan;
  final VoidCallback onSebelum;
  final VoidCallback onSesudah;

  const _PemilihBulan(
      {required this.bulan, required this.onSebelum, required this.onSesudah});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(onPressed: onSebelum, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Text(
              namaBulan(bulan),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(onPressed: onSesudah, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  final int pemasukan;
  final int pengeluaran;

  const _KartuRingkasan({required this.pemasukan, required this.pengeluaran});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final saldo = pemasukan - pengeluaran;

    Widget kolom(String label, int nilai, Color warna, IconData ikon) => Expanded(
          child: Row(
            children: [
              Icon(ikon, color: warna, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: tt.labelMedium),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(rupiah(nilai),
                          style: tt.titleSmall?.copyWith(color: warna)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saldo bulan ini', style: tt.labelLarge),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(rupiah(saldo),
                  style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                kolom('Pemasukan', pemasukan, Colors.green.shade700,
                    Icons.arrow_downward),
                const SizedBox(width: 12),
                kolom('Pengeluaran', pengeluaran, Colors.red.shade700,
                    Icons.arrow_upward),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderHari extends StatelessWidget {
  final DateTime tanggal;
  final List<Transaksi> transaksi;

  const _HeaderHari({required this.tanggal, required this.transaksi});

  @override
  Widget build(BuildContext context) {
    final bersih = transaksi.fold<int>(
        0, (a, t) => t.jenis == Jenis.masuk ? a + t.jumlah : a - t.jumlah);
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          Expanded(child: Text(tanggalPanjang(tanggal), style: tt.labelLarge)),
          Text(rupiah(bersih), style: tt.labelLarge),
        ],
      ),
    );
  }
}

class _ItemTransaksi extends StatelessWidget {
  final Transaksi transaksi;
  final Kategori? kategori;
  final VoidCallback onTap;

  const _ItemTransaksi(
      {required this.transaksi, required this.kategori, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final masuk = transaksi.jenis == Jenis.masuk;
    final warna = kategori?.color ?? Colors.grey;
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: warna.withAlpha(40),
        child: Icon(kategori?.iconData ?? Icons.help_outline, color: warna),
      ),
      title: Text(kategori?.nama ?? 'Tanpa kategori'),
      subtitle: transaksi.catatan.isEmpty
          ? null
          : Text(transaksi.catatan, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        '${masuk ? '+' : '-'} ${rupiah(transaksi.jumlah)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: masuk ? Colors.green.shade700 : Colors.red.shade700,
        ),
      ),
    );
  }
}
