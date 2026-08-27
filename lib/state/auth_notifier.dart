import 'package:flutter/foundation.dart';

import '../services/auth/auth_service.dart';

/// Exposes the current [AppUser] to the widget tree. Backed by [GuestAuthService]
/// in this build; swapping in a Supabase-backed [AuthService] requires no UI
/// changes (spec §27).
class AuthNotifier extends ChangeNotifier {
  AuthNotifier(this._auth);

  final AuthService _auth;

  AppUser get user => _auth.currentUser;
  bool get isSignedIn => _auth.isSignedIn;
  bool get isGuest => _auth.currentUser.isGuest;

  Future<void> continueAsGuest() async {
    await _auth.continueAsGuest();
    notifyListeners();
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  /// Passthrough for screens that want to attempt a (currently unavailable)
  /// credentialed action and surface the resulting message.
  AuthService get service => _auth;
}
