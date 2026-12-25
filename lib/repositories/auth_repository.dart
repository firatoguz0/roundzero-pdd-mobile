import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../services/supabase_service.dart';

/// Kayıt, giriş, çıkış ve şifre işlemleri. Her hata `AppFailure`'a çevrilir.
class AuthRepository {
  const AuthRepository(this._service);

  final SupabaseService _service;

  GoTrueClient get _auth => _service.client.auth;

  /// Oturum açık kullanıcının kimliği; oturum yoksa `null`.
  String? get currentUserId => _auth.currentUser?.id;

  /// Oturum olaylarını dinler. Dinlemeye başlandığında mevcut durum da bir
  /// kez bildirilir (uygulama açılışında oturum zaten kayıtlı olabilir).
  Stream<AuthState> authChanges() async* {
    yield AuthState(AuthChangeEvent.initialSession, _auth.currentSession);
    // Yenileme hatası akışa istisna olarak da gelir; ardından `signedOut`
    // olayı geldiği için istisnayı yutmak güvenlidir.
    yield* _auth.onAuthStateChange.handleError((Object _) {});
  }

  /// Hesap açar. Rol gönderilmez; rolü takıma girerken davet kodu belirler.
  ///
  /// Dönen değer oturumun hemen açılıp açılmadığıdır. Supabase'de "Confirm
  /// email" açıksa oturum gelmez, kullanıcı önce e-postasını doğrular.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required bool healthConsent,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'health_consent': healthConsent},
      );
      return response.session != null;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Çıkış yapar. `supabase_flutter` önce yerel oturumu siler, sonra sunucuya
  /// "oturumu iptal et" der. Telefon çevrimdışıysa o ikinci istek hata verir;
  /// ama kullanıcı zaten çıkmıştır, bu yüzden hata gösterilmez.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      if (_auth.currentSession == null) return;
      throw AppFailure.from(error);
    }
  }

  /// Şifre sıfırlama e-postası gönderir. Bağlantıya dokunulunca uygulama
  /// `roundzero://reset` adresiyle açılır (AndroidManifest + Supabase paneli).
  ///
  /// Hesabın var olup olmadığı belli edilmez (docs/modules/user-management.md):
  /// bağlantı sorunu dışındaki Auth hataları sessizce geçilir ve ekran her
  /// durumda aynı "E-posta gönderildi" mesajını gösterir.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: passwordResetRedirect,
      );
    } on AuthRetryableFetchException catch (error) {
      throw AppFailure.from(error);
    } on AuthException {
      return;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Sıfırlama bağlantısıyla gelen oturumda yeni şifreyi belirler.
  Future<void> updatePassword(String newPassword) async {
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Oturum açıkken şifre değiştirir. Supabase mevcut şifreyi kendiliğinden
  /// sormaz; bu yüzden önce aynı hesapla yeniden giriş yapılarak doğrulanır.
  /// Yanlışsa oturum etkilenmez. Değişiklikten sonra Supabase diğer
  /// cihazların oturumlarını kapatır.
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    try {
      await _auth.signInWithPassword(
        email: _auth.currentUser?.email,
        password: current,
      );
      // Panelde "mevcut şifre zorunlu" ayarı açılırsa sunucu da denetler.
      await _auth.updateUser(
        UserAttributes(password: next, currentPassword: current),
      );
    } on AuthException catch (error) {
      if (error.code == 'invalid_credentials') {
        throw const AppFailure('Mevcut şifre hatalı.');
      }
      throw AppFailure.from(error);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  static const passwordResetRedirect = 'roundzero://reset';
}
