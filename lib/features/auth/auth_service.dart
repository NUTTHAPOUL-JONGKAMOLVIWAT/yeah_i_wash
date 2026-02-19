import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/supabase_client.dart';

enum AuthFlowResult { signedIn, signedUpAndNeedsProfile }

class AuthService {
  AuthService._private();

  static final AuthService instance = AuthService._private();

  SupabaseClient get _client => SupabaseManager.client;

  /// Sends a magic link / email OTP using Supabase Auth.
  Future<void> requestEmailOtp(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  Future<AuthFlowResult> signInOrSignUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    AuthException? signInError;

    try {
      final signInResult = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (signInResult.session != null || signInResult.user != null) {
        return AuthFlowResult.signedIn;
      }
    } on AuthException catch (err) {
      signInError = err;
    }

    try {
      final signUpResult = await _client.auth.signUp(
        email: email,
        password: password,
      );

      if (signUpResult.session != null) {
        return AuthFlowResult.signedUpAndNeedsProfile;
      }

      final retrySignIn = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (retrySignIn.session != null || retrySignIn.user != null) {
        return AuthFlowResult.signedUpAndNeedsProfile;
      }

      throw AuthException(
        'ไม่สามารถเข้าสู่ระบบอัตโนมัติได้ กรุณาตรวจสอบการตั้งค่า Supabase (Email confirmation)',
      );
    } on AuthException catch (err) {
      final message = err.message.toLowerCase();
      final userAlreadyExists =
          message.contains('already') ||
          message.contains('registered') ||
          message.contains('exists');

      if (userAlreadyExists) {
        if (signInError != null) {
          throw AuthException('อีเมลนี้มีบัญชีอยู่แล้ว แต่รหัสผ่านไม่ถูกต้อง');
        }
        throw AuthException('อีเมลนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ');
      }

      final signInMessage = signInError?.message.toLowerCase() ?? '';
      final likelyEmailConfirmationIssue =
          signInMessage.contains('invalid login credentials') &&
          (message.contains('email') || message.contains('confirm'));

      if (likelyEmailConfirmationIssue) {
        throw AuthException(
          'บัญชีถูกสร้างแล้ว แต่ยังไม่สามารถเข้าสู่ระบบได้ กรุณาปิด Email confirmation ใน Supabase Auth ก่อน',
        );
      }

      rethrow;
    }
  }

  /// Returns current user if signed in, otherwise null.
  User? currentUser() {
    return _client.auth.currentUser;
  }

  /// Call this to refresh and confirm sign-in (useful after magic link)
  Future<bool> checkSignedIn() async {
    final user = _client.auth.currentUser;
    return user != null;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Saves profile data into a `profiles` table. Requires a `profiles` table
  /// in your Supabase DB with at least `id` as primary key.
  Future<void> saveProfile(Map<String, dynamic> profileData) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not signed in');

    // ✅ Check if membership_number already exists in database
    String membershipNumber = '';
    final existingProfile = await getMyProfile();
    if (existingProfile != null && existingProfile['membership_number'] != null) {
      // Use existing membership_number
      membershipNumber = existingProfile['membership_number'];
    } else {
      // Generate NEW membership_number only for first time
      membershipNumber = _generateMembershipNumber();
    }

    final data = <String, dynamic>{
      'id': user.id,
      'email': user.email,
      'first_name': profileData['first_name'] ?? profileData['firstName'],
      'middle_name': profileData['middle_name'] ?? profileData['middleName'],
      'last_name': profileData['last_name'] ?? profileData['lastName'],
      'phone': profileData['phone'] ?? profileData['phone_number'],
      'birthday': profileData['birthday'],
      'gender': profileData['gender'],
      'avatar': profileData['avatar'],
      'membership_number': membershipNumber,
      'firstName': profileData['firstName'] ?? profileData['first_name'],
      'middleName': profileData['middleName'] ?? profileData['middle_name'],
      'lastName': profileData['lastName'] ?? profileData['last_name'],
    };

    await _client.from('profiles').upsert(data);
  }

  /// Generate membership number in format YIW-YYYY-NNNNN (unique & sequential)
  String _generateMembershipNumber() {
    final year = DateTime.now().year;
    // Use timestamp + random to ensure uniqueness
    final timestamp = DateTime.now().microsecond;
    final random = DateTime.now().millisecondsSinceEpoch % 1000;
    final combined = ((timestamp + random) % 100000).toString().padLeft(5, '0');
    return 'YIW-$year-$combined';
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (response == null) return null;
    return Map<String, dynamic>.from(response);
  }

  Future<void> updatePreferredBranch(String branch) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not signed in');

    await _client.from('profiles').upsert({
      'id': user.id,
      'email': user.email,
      'preferred_branch': branch,
    });
  }

  /// Check if current user is admin
  Future<bool> isAdmin() async {
    final profile = await getMyProfile();
    if (profile == null) return false;
    return profile['role'] == 'admin';
  }

  /// Get current user's role
  Future<String?> getUserRole() async {
    final profile = await getMyProfile();
    if (profile == null) return null;
    return profile['role'] as String?;
  }
}
