import '../../../../core/failures.dart';
import '../../../../core/security/security_policy.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Satu operasi bisnis: validasi kredensial + minta sesi ke repository.
///
/// Validasi dipindahkan ke sini (aturan bisnis) — bukan widget, bukan
/// data — sehingga bisa diunit-test tanpa backend.
class Login {
  const Login(this._repository);

  final AuthRepository _repository;

  Future<({AuthSession? session, Failure? failure})> call({
    required String email,
    required String password,
  }) async {
    // Normalisasi di domain: UI bukan satu-satunya pemanggil use case,
    // jadi spasi di tepi email tidak boleh bergantung pada `trim()` widget.
    final normalizedEmail = email.trim();
    if (!SecurityPolicy.isValidEmail(normalizedEmail) ||
        !SecurityPolicy.isValidPassword(password)) {
      return (
        session: null,
        failure: const AuthFailure('Email atau kata sandi tidak valid'),
      );
    }
    return _repository.login(email: normalizedEmail, password: password);
  }
}
