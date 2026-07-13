// Format angka Rupiah dengan pemisah ribuan titik, tanpa desimal.
// formatRupiah(2150) -> "Rp 2.150"
String formatRupiah(num? value) {
  final v = (value ?? 0).round();
  final digits = v.abs().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return 'Rp ${v < 0 ? '-' : ''}$buffer';
}
