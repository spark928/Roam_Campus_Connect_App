import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> signIn() async {
    // 1. Open Google account selection.
    final googleUser = await _googleSignIn.authenticate();

    // 2. Validate NIT Calicut email.
    final email = googleUser.email.trim().toLowerCase();
    final emailParts = email.split('@');

    final isAllowedEmail =
        emailParts.length == 2 &&
            emailParts[0].isNotEmpty &&
            emailParts[1] == 'nitc.ac.in' ||
        email == 'stevepauljoju2006@gmail.com';
    ;

    if (!isAllowedEmail) {
      await _googleSignIn.signOut();

      throw const AuthException(
        'Only NIT Calicut email accounts are allowed.',
      );
    }

    // 3. Get Google's authentication tokens.
    final authorization =
        await googleUser.authorizationClient.authorizationForScopes([
          'email',
        ]) ??
        await googleUser.authorizationClient.authorizeScopes(['email']);

    final idToken = googleUser.authentication.idToken;

    if (idToken == null) {
      throw const AuthException(
        'Google did not return an ID token.',
      );
    }

    // 4. Authenticate with Supabase.
    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: authorization.accessToken,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await _googleSignIn.signOut();
  }
}
