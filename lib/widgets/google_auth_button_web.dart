import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart';

import '../services/google_auth_service.dart';

class GoogleAuthButton extends StatefulWidget {
  final String label;
  final bool isSignUp;
  final ValueChanged<Map<String, dynamic>> onAuthenticated;

  const GoogleAuthButton({
    super.key,
    required this.label,
    required this.isSignUp,
    required this.onAuthenticated,
  });

  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  StreamSubscription<GoogleSignInAccount?>? _subscription;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _subscription = GoogleAuthService.onCurrentUserChanged.listen((account) {
      if (account != null) _completeSignIn(account);
    });
  }

  Future<void> _completeSignIn(GoogleSignInAccount account) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final user = await GoogleAuthService.authenticateAccount(account);
      if (mounted) widget.onAuthenticated(user);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: _isLoading
          ? const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Center(
              child: renderButton(
                configuration: GSIButtonConfiguration(
                  type: GSIButtonType.standard,
                  theme: isDark
                      ? GSIButtonTheme.filledBlack
                      : GSIButtonTheme.outline,
                  size: GSIButtonSize.large,
                  text: widget.isSignUp
                      ? GSIButtonText.signupWith
                      : GSIButtonText.continueWith,
                  shape: GSIButtonShape.pill,
                  minimumWidth: 250,
                  locale: 'id',
                ),
              ),
            ),
    );
  }
}
