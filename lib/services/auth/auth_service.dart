import '../../core/errors/app_exception.dart';
import '../preferences/preferences_service.dart';

/// Identity of the current session.
class AppUser {
  const AppUser({
    required this.id,
    required this.isGuest,
    this.email,
    this.name,
  });

  final String id;
  final bool isGuest;
  final String? email;
  final String? name;

  static const guest = AppUser(id: 'guest', isGuest: true, name: 'Guest');
}

/// Auth contract. Only [GuestAuthService] is wired in this build; a
/// `SupabaseAuthService` implementing the same interface is the planned
/// follow-up (see docs/AUTHENTICATION.md, docs/SUPABASE_FUTURE.md).
abstract interface class AuthService {
  AppUser get currentUser;
  bool get isSignedIn;

  Future<AppUser> continueAsGuest();
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> signUp({
    required String email,
    required String password,
    String? name,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  /// Account deletion — requires a backend. Throws [FeatureUnavailableException]
  /// until an authenticated backend is connected.
  Future<void> deleteAccount();
}

/// Local-only implementation: guest mode always works; every credentialed
/// operation is a no-op that reports "coming soon" rather than faking success.
class GuestAuthService implements AuthService {
  GuestAuthService(this._prefs);

  final PreferencesService _prefs;
  AppUser _user = AppUser.guest;

  @override
  AppUser get currentUser => _user;

  @override
  bool get isSignedIn => !_user.isGuest;

  @override
  Future<AppUser> continueAsGuest() async {
    await _prefs.setGuest(true);
    _user = AppUser.guest;
    return _user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => throw const FeatureUnavailableException(
    'Authentication is not enabled yet. You can keep using every tool in '
    'guest mode.',
  );

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    String? name,
  }) async => throw const FeatureUnavailableException(
    'Authentication is not enabled yet. You can keep using every tool in '
    'guest mode.',
  );

  @override
  Future<void> sendPasswordReset(String email) async =>
      throw const FeatureUnavailableException(
        'Authentication is not enabled yet. Password reset will work once '
        'account services are connected.',
      );

  @override
  Future<void> signOut() async {
    _user = AppUser.guest;
  }

  @override
  Future<void> deleteAccount() async => throw const FeatureUnavailableException(
    'Account deletion will be available when account services are enabled.',
  );
}
