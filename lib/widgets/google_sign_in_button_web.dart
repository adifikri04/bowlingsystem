import 'package:flutter/material.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:google_sign_in_web/google_sign_in_web.dart' as web;

Widget buildWebSignInButton({required bool isSignUp}) {
  if (GoogleSignInPlatform.instance is! web.GoogleSignInPlugin) {
    return const SizedBox.shrink();
  }
  
  return SizedBox(
    width: double.infinity,
    child: (GoogleSignInPlatform.instance as web.GoogleSignInPlugin).renderButton(
      configuration: web.GSIButtonConfiguration(
        type: web.GSIButtonType.standard,
        theme: web.GSIButtonTheme.outline,
        size: web.GSIButtonSize.large,
        text: isSignUp ? web.GSIButtonText.signupWith : web.GSIButtonText.continueWith,
        shape: web.GSIButtonShape.rectangular,
      ),
    ),
  );
}
