import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _ribuan = NumberFormat.decimalPattern('id_ID');

String rupiah(int nilai) => _rupiah.format(nilai);
String ribuan(int nilai) => _ribuan.format(nilai);

String namaBulan(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);
String tanggalPanjang(DateTime d) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);

int angkaDari(String teks) =>
    int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Memformat input angka jadi 1.250.000 saat diketik.
class RibuanFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digit = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.isEmpty) return const TextEditingValue(text: '');
    if (digit.length > 15) digit = digit.substring(0, 15);
    final teks = _ribuan.format(int.parse(digit));
    return TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
  }
}
