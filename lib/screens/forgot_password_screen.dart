import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

/// Forgot Password screen - EMAIL ONLY.
/// Fixed: an email that never signed up does NOT get a link.
/// AuthService.resetPassword first checks Firestore users:
/// if no account with this email, it throws user-not-found
/// and no mail is sent.
/// After the link is sent, the password is reset like this:
/// 1. Open Gmail, click the reset link.
/// 2. On the Firebase page that opens, type the NEW password twice.
/// 3. Come back to OLX Lite and login with the NEW password.
/// There is NO in-app reset anymore - no code to copy from the
/// link, no Set New Password screen. The Firebase page does it.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail);
  bool _isLoading = false;
  bool _sent = false;
  String _error = '';

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    final String email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Please enter a valid email address.';
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _error = '';
    });
    try {
      final AuthService auth =
          Provider.of<AuthService>(context, listen: false);
      await auth.resetPassword(email);
      setState(() {
        _sent = true;
      });
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'user-not-found') {
          _error =
              'No account found with this email. This mail never signed up, so no reset link was sent. Please create a new account first.';
        } else {
          _error = e.message ?? 'Could not send the reset link. Try again.';
        }
      });
    } catch (_) {
      setState(() {
        _error = 'Could not send the reset link. Try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Forgot password'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 16),
              const Icon(
                Icons.lock_reset,
                size: 48,
                color: Color(0xFF00A49F),
              ),
              const SizedBox(height: 16),
              const Text(
                'Reset your password',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the email of your account. We will send you a link to set a new password.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              if (_sent) ...<Widget>[
                Text(
                  'Reset link sent to ${_emailController.text.trim()}.',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '1. Open Gmail and click the reset link.\n'
                  '2. On the page that opens, type your NEW password twice and submit.\n'
                  '3. Come back to OLX Lite and login with your NEW password.',
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text('Back to Login'),
                  ),
                ),
              ] else ...<Widget>[
                const Text(
                  'EMAIL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'Enter your email',
                  ),
                ),
                const SizedBox(height: 16),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _error,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _sendResetLink,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Send reset link'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}