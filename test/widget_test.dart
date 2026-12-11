import 'package:catatan_kas/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('format rupiah', () {
    expect(rupiah(1250000).replaceAll(' ', ' '), 'Rp 1.250.000');
  });

  test('parse angka dari input', () {
    expect(angkaDari('1.250.000'), 1250000);
    expect(angkaDari(''), 0);
  });
}
