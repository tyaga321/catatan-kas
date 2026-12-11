import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/models.dart';
import '../utils/format.dart';

class FormTransaksiScreen extends StatefulWidget {
  final Transaksi? transaksi;

  const FormTransaksiScreen({super.key, this.transaksi});

  @override
  State<FormTransaksiScreen> createState() => _FormTransaksiScreenState();
}

class _FormTransaksiScreenState extends State<FormTransaksiScreen> {
  final _db = AppDatabase.instance;
  final _formKey = GlobalKey<FormState>();
  final _jumlahC = TextEditingController();
  final _catatanC = TextEditingController();

  late Jenis _jenis;
  late DateTime _tanggal;
  int? _kategoriId;
  List<Kategori> _semuaKategori = [];

  bool get _modeEdit => widget.transaksi != null;

  @override
  void initState() {
    super.initState();
    final t = widget.transaksi;
    _jenis = t?.jenis ?? Jenis.keluar;
    _tanggal = t?.tanggal ?? DateTime.now();
    _kategoriId = t?.kategoriId;
    if (t != null) {
      _jumlahC.text = ribuan(t.jumlah);
      _catatanC.text = t.catatan;
    }
    _db.semuaKategori().then((k) {
      if (mounted) setState(() => _semuaKategori = k);
    });
  }

  @override
  void dispose() {
    _jumlahC.dispose();
    _catatanC.dispose();
    super.dispose();
  }

  List<Kategori> get _kategoriTampil =>
      _semuaKategori.where((k) => k.jenis == _jenis).toList();

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (hasil != null) {
      setState(() => _tanggal = DateTime(hasil.year, hasil.month, hasil.day,
          _tanggal.hour, _tanggal.minute));
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_kategoriId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilih kategori dulu')));
      return;
    }
    final t = Transaksi(
      id: widget.transaksi?.id,
      jenis: _jenis,
      jumlah: angkaDari(_jumlahC.text),
      kategoriId: _kategoriId!,
      catatan: _catatanC.text.trim(),
      tanggal: _tanggal,
    );
    if (_modeEdit) {
      await _db.ubahTransaksi(t);
    } else {
      await _db.tambahTransaksi(t);
    }
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi ini akan dihapus permanen.'),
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
    await _db.hapusTransaksi(widget.transaksi!.id!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeEdit ? 'Edit Transaksi' : 'Tambah Transaksi'),
        actions: [
          if (_modeEdit)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: _hapus,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<Jenis>(
              segments: const [
                ButtonSegment(
                  value: Jenis.keluar,
                  label: Text('Pengeluaran'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: Jenis.masuk,
                  label: Text('Pemasukan'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_jenis},
              onSelectionChanged: (s) => setState(() {
                _jenis = s.first;
                final cocok = _kategoriTampil.any((k) => k.id == _kategoriId);
                if (!cocok) _kategoriId = null;
              }),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _jumlahC,
              autofocus: !_modeEdit,
              keyboardType: TextInputType.number,
              inputFormatters: [RibuanFormatter()],
              style: tt.headlineSmall,
              decoration: const InputDecoration(
                labelText: 'Jumlah',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  angkaDari(v ?? '') <= 0 ? 'Isi jumlah lebih dari 0' : null,
            ),
            const SizedBox(height: 20),
            Text('Kategori', style: tt.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _kategoriTampil)
                  ChoiceChip(
                    avatar: Icon(k.iconData, color: k.color, size: 18),
                    label: Text(k.nama),
                    selected: _kategoriId == k.id,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _kategoriId = k.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(tanggalPanjang(_tanggal)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: _pilihTanggal,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _catatanC,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _simpan,
              icon: const Icon(Icons.check),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
