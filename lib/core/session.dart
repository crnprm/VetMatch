import 'package:firebase_auth/firebase_auth.dart';

/// Signs out a session saved on the device whose account no longer exists,
/// e.g. after the emulators were restarted with fresh data. Without this the
/// app treats the user as signed in but cannot read anything.
Future<void> dropStaleSession() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    await user.reload();
  } on FirebaseAuthException catch (e) {
    // Offline is not a reason to sign out.
    if (e.code != 'network-request-failed') await FirebaseAuth.instance.signOut();
  }
}
