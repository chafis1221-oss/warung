String _twoDigits(int value) => value.toString().padLeft(2, '0');

String _groupDigits(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatRupiah(int value) {
  final sign = value < 0 ? '-' : '';
  return '${sign}Rp ${_groupDigits(value)}';
}

String formatThousands(int value) => _groupDigits(value);

String formatDateTime(DateTime? value) {
  if (value == null) return '-';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = value.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year} '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

String formatClock(DateTime? value) {
  if (value == null) return '-';
  final local = value.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}
