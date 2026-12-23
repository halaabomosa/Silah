import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _a = FirebaseAuth.instance;

  Future<void> guest() => _a.signInAnonymously();

  Future<void> signIn(String email, String password) =>
      _a.signInWithEmailAndPassword(email: email.trim(), password: password);

  /// لو المستخدم ضيف: بنربط الإيميل بنفس الحساب (البيانات متضيعش).
  Future<void> register(String email, String password) async {
    final u = _a.currentUser;
    if (u != null && u.isAnonymous) {
      await u.linkWithCredential(
          EmailAuthProvider.credential(email: email.trim(), password: password));
    } else {
      await _a.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
    }
  }

  /// بيبعت إيميل فيه رابط من Firebase لإعادة تعيين كلمة المرور.
  Future<void> resetPassword(String email) =>
      _a.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _a.signOut();
}
