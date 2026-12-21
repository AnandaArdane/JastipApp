import 'package:google_sign_in/google_sign_in.dart';

/// Akses ke akun Google pengguna. Dipisah dari klien Drive supaya bisa diganti
/// saat uji.
abstract class GoogleAuth {
  const GoogleAuth();

  /// Email akun yang sedang tersambung, atau null kalau belum masuk.
  Future<String?> signedInEmail();

  /// Token akses untuk Drive. [interactive] true boleh memunculkan layar masuk
  /// Google. [refresh] true membuang token lama (dipakai setelah 401).
  /// Melempar [GoogleAuthException] bila gagal atau dibatalkan.
  Future<String> accessToken({bool interactive = true, bool refresh = false});

  Future<void> signOut();
}

class GoogleAuthException implements Exception {
  GoogleAuthException(this.message, {this.cancelled = false});
  final String message;
  final bool cancelled;
  @override
  String toString() => message;
}

/// Implementasi dengan `google_sign_in` (Android dan iPhone).
///
/// Android memerlukan ID klien "Web application" lewat
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. iPhone memerlukan
/// `GIDClientID` di Info.plist (atau `--dart-define=GOOGLE_CLIENT_ID=...`).
class DeviceGoogleAuth extends GoogleAuth {
  const DeviceGoogleAuth();

  /// Hanya file yang dibuat aplikasi ini (folder Jastip dan isinya).
  static const driveScope = 'https://www.googleapis.com/auth/drive.file';

  static const _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const _clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  static Future<void>? _init;
  static String? _lastToken;

  static Future<void> _ensureInit() =>
      _init ??= GoogleSignIn.instance.initialize(
        clientId: _clientId.isEmpty ? null : _clientId,
        serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
      );

  Future<GoogleSignInAccount?> _current({required bool interactive}) async {
    await _ensureInit();
    final g = GoogleSignIn.instance;
    final quiet = g.attemptLightweightAuthentication();
    final account = quiet == null ? null : await quiet;
    if (account != null || !interactive) return account;
    if (!g.supportsAuthenticate()) {
      throw GoogleAuthException(
        'Masuk Google tidak didukung di perangkat ini.',
      );
    }
    return g.authenticate(scopeHint: const [driveScope]);
  }

  @override
  Future<String?> signedInEmail() async {
    try {
      return (await _current(interactive: false))?.email;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> accessToken({
    bool interactive = true,
    bool refresh = false,
  }) async {
    try {
      final account = await _current(interactive: interactive);
      if (account == null) {
        throw GoogleAuthException('Belum masuk ke akun Google.');
      }
      final client = account.authorizationClient;
      final old = _lastToken;
      if (refresh && old != null) {
        await client.clearAuthorizationToken(accessToken: old);
      }
      final authz =
          await client.authorizationForScopes(const [driveScope]) ??
          (interactive
              ? await client.authorizeScopes(const [driveScope])
              : null);
      if (authz == null) {
        throw GoogleAuthException('Izin Google Drive belum diberikan.');
      }
      return _lastToken = authz.accessToken;
    } on GoogleSignInException catch (e) {
      final cancelled =
          e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted;
      throw GoogleAuthException(
        cancelled ? 'Dibatalkan.' : 'Gagal masuk Google (${e.code.name}).',
        cancelled: cancelled,
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _ensureInit();
    _lastToken = null;
    await GoogleSignIn.instance.signOut();
  }
}
