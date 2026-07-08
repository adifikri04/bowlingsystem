import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthService() {
    // Listen to Google Sign-In events (critical for Web support)
    GoogleSignIn.instance.authenticationEvents.listen((event) async {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        try {
          await _handleGoogleSignInAccount(event.user);
        } catch (e) {
          print("Error handling web google sign in: $e");
        }
      }
    });
  }

  // Get current user model
  Future<UserModel?> getUserModel(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
    } catch (e) {
      print("Error getting user model: $e");
    }
    return null;
  }

  // Auth state changes
  Stream<User?> get user => _auth.authStateChanges();

  // Sign up
  Future<UserModel?> signUp(String email, String password, String fullName) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      User? user = result.user;

      if (user != null) {
        // Create user document in Firestore
        UserModel newUser = UserModel(
          uid: user.uid,
          fullName: fullName,
          email: email,
          role: 'user', // Default role
        );
        await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
        return newUser;
      }
    } catch (e) {
      print("Sign up error: $e");
      rethrow;
    }
    return null;
  }

  // Sign in
  Future<UserModel?> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      User? user = result.user;
      if (user != null) {
        return await getUserModel(user.uid);
      }
    } catch (e) {
      print("Sign in error: $e");
      rethrow;
    }
    return null;
  }

  // Internal handler for Google accounts (used by both web and mobile)
  Future<UserModel?> _handleGoogleSignInAccount(GoogleSignInAccount account) async {
    final GoogleSignInAuthentication googleAuth = account.authentication;
    
    String? accessToken;
    try {
      final authClient = account.authorizationClient;
      final authz = await authClient.authorizationForScopes(['email', 'profile']);
      accessToken = authz?.accessToken;
    } catch (e) {
      print("Could not get access token (expected on some web flows): $e");
    }

    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: accessToken,
      idToken: googleAuth.idToken,
    );

    UserCredential result = await _auth.signInWithCredential(credential);
    User? user = result.user;

    if (user != null) {
      DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        // New user, create model
        UserModel newUser = UserModel(
          uid: user.uid,
          fullName: user.displayName ?? 'Google User',
          email: user.email ?? '',
          role: 'user', // Default role
        );
        await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
        return newUser;
      } else {
        // Existing user
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
    }
    return null;
  }

  // Sign in with Google (Interactive prompt for Mobile)
  Future<UserModel?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount account = await GoogleSignIn.instance.authenticate();
      return await _handleGoogleSignInAccount(account);
      
    } on GoogleSignInException catch (e) {
      // User canceled sign-in or other errors
      print("Google Sign in exception: ${e.code}");
    } catch (e) {
      print("Google Sign in error: $e");
      rethrow;
    }
    return null;
  }

  // Sign out
  Future<void> signOut() async {
    try {
      return await _auth.signOut();
    } catch (e) {
      print("Sign out error: $e");
      return null;
    }
  }
}
