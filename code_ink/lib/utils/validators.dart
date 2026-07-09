class Validators {
  static String? required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label obrigatorio' : null;

  static String? email(String? v) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v ?? '')
      ? null
      : 'E-mail invalido';

  static String? phone(String? v) =>
      RegExp(r'^\+?[\d\s()-]{10,}$').hasMatch(v ?? '')
      ? null
      : 'Telefone invalido';

  static String? password(String? v) =>
      (v?.trim().length ?? 0) >= 6 ? null : 'Minimo 6 caracteres';

  static String? cpf(String? v) => _isCpf(v) ? null : 'CPF invalido';

  static bool _isCpf(String? v) {
    final cpf = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (cpf.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(cpf)) return false;
    final digits = cpf.split('').map(int.parse).toList();
    final d1 = _digit(digits, 9, 10);
    final d2 = _digit(digits, 10, 11);
    return d1 == digits[9] && d2 == digits[10];
  }

  static int _digit(List<int> digits, int size, int weight) {
    var sum = 0;
    for (var i = 0; i < size; i++) {
      sum += digits[i] * (weight - i);
    }
    final rest = 11 - (sum % 11);
    return rest > 9 ? 0 : rest;
  }
}
