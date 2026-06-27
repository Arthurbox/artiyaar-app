import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: "112990443236-0jlh32b1chcr6lpai8nfgdpcvsjousdd.apps.googleusercontent.com",
  );

  // Stream to track auth state
  Stream<User?> get user => _auth.authStateChanges();

  // Phone Authentication Variables
  String? _verificationId;
  int? _resendToken;

  // Sign up with Email and Password
  Future<UserCredential?> registerWithEmail(String email, String password) async {
    try {
      debugPrint("AuthService: Attempting email registration for $email");
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ).timeout(const Duration(seconds: 20));
      debugPrint("AuthService: Email registration successful");
      return result;
    } catch (e) {
      debugPrint("AuthService: Error during email registration: $e");
      rethrow;
    }
  }

  // Sign in with Email and Password
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      debugPrint("AuthService: Attempting email sign-in for $email");
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      ).timeout(const Duration(seconds: 20));
      debugPrint("AuthService: Email sign-in successful");
      return result;
    } catch (e) {
      debugPrint("AuthService: Error during email sign-in: $e");
      rethrow;
    }
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      debugPrint("Error sending password reset email: $e");
      rethrow;
    }
  }

  // Verify phone number and send SMS
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
    required Function(PhoneAuthCredential credential) onAutoVerify,
  }) async {
    try {
      // IMPORTANT : Désactive la vérification reCAPTCHA (qui ouvre le navigateur) pour résoudre le bug de la page figée
      await _auth.setSettings(appVerificationDisabledForTesting: true);

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        
        // Auto-verification (Android only)
        verificationCompleted: (PhoneAuthCredential credential) async {
          debugPrint("Phone verification completed automatically");
          onAutoVerify(credential);
        },
        
        // Verification failed
        verificationFailed: (FirebaseAuthException e) {
          debugPrint("Phone verification failed: ${e.message}");
          if (e.code == 'invalid-phone-number') {
            onError('Le numéro de téléphone est invalide');
          } else if (e.code == 'too-many-requests') {
            onError('Trop de tentatives. Veuillez réessayer plus tard');
          } else {
            onError('Erreur de vérification: ${e.message}');
          }
        },
        
        // Code sent successfully
        codeSent: (String verificationId, int? resendToken) {
          debugPrint("SMS code sent to $phoneNumber");
          _verificationId = verificationId;
          _resendToken = resendToken;
          onCodeSent(verificationId);
        },
        
        // Auto-retrieval timeout
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint("Auto-retrieval timeout");
          _verificationId = verificationId;
        },
        
        // For resending code
        forceResendingToken: _resendToken,
      );
    } catch (e) {
      debugPrint("Error during phone verification: $e");
      onError('Erreur lors de l\'envoi du SMS: $e');
    }
  }

  // Sign in with phone credential (after SMS code verification)
  Future<UserCredential?> signInWithPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint("Error signing in with phone credential: $e");
      rethrow;
    }
  }

  // Sign in with auto-verified credential
  Future<UserCredential?> signInWithAutoCredential(PhoneAuthCredential credential) async {
    try {
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint("Error signing in with auto credential: $e");
      rethrow;
    }
  }

  // Resend verification code
  Future<void> resendVerificationCode({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await verifyPhoneNumber(
      phoneNumber: phoneNumber,
      onCodeSent: onCodeSent,
      onError: onError,
      onAutoVerify: (credential) {
        // Handle auto-verify if needed
      },
    );
  }

  // Check if user exists in Firestore
  Future<bool> isUserRegistered(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return doc.exists;
    } catch (e) {
      debugPrint("AuthService: Error checking user registration: $e");
      return false;
    }
  }

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      debugPrint("AuthService: Starting Google Sign-In flow...");
      
      // Trigger the authentication flow
      // On Android, this might fail if SHA-1 is missing in Firebase Console
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        debugPrint("AuthService: Google Sign-In cancelled by user.");
        return null;
      }

      debugPrint("AuthService: Google User obtained: ${googleUser.email}");

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      debugPrint("AuthService: Google Auth tokens obtained.");

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      final result = await _auth.signInWithCredential(credential).timeout(const Duration(seconds: 20));
      debugPrint("AuthService: Firebase Sign-In successful for ${result.user?.email}");
      return result;
    } catch (e) {
      debugPrint("AuthService: Error during Google Sign-In: $e");
      if (e.toString().contains('network_error')) {
        debugPrint("AuthService: Network error detected. Check internet connection.");
      } else if (e.toString().contains('7:')) {
        debugPrint("AuthService: Common Google Sign-In error 7. Check SHA-1 and package name.");
      }
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      debugPrint("Error during sign out: $e");
    }
  }

  // Get current user
  User? get currentUser => _auth.currentUser;
  
  // Get verification ID (for testing purposes)
  String? get verificationId => _verificationId;
}
