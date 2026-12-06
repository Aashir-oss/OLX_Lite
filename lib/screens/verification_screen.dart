import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

/// Verification page - EMAIL ONLY.
///
/// Opens after Sign Up and after Login, for a registered user.
/// Email is verified by clicking the link Firebase sends to the mail.
/// User clicks the link in Gmail, then taps Verify.
/// The link click sets emailVerified in Firebase Auth.
/// Phone verification (SMS code) is REMOVED - no phone check here.
/// Home only opens when email is verified.
///
/// Note: the old constructor (loginInput, isPhone) is kept unchanged
/// so Login and Sign Up still compile without changes. isPhone is
/// now ignored - phone is not verified anymore.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({
    super.key,
    required this.loginInput,
    required this.isPhone,
  });

  final String loginInput;
  final bool isPhone;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isLoadingEmail = false;
  bool _isSendingEmail = false;
  bool _emailVerified = false;
  String _email = '';
  String _emailMessage = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final AuthService auth =
        Provider.of<AuthService>(context, listen: false);
    final String email = auth.currentUser?.email ?? '';
    final bool emailAlready = auth.currentUser?.emailVerified ?? false;
    // Email comes from the logged-in account first. If that is empty,
    // use the login input, but only if it is an email, not a phone.
    String loginEmail = '';
    if (AuthService.isEmailInput(widget.loginInput)) {
      loginEmail = widget.loginInput.trim();
    }
    _email = email.isNotEmpty ? email : loginEmail;
    setState(() {
      _emailVerified = emailAlready;
    });
    if (!_emailVerified && _email.isNotEmpty) {
      await _sendEmailLink();
    }
  }

  Future<void> _sendEmailLink() async {
    setState(() {
      _isSendingEmail = true;
      _error = '';
    });
    try {
      final AuthService auth =
          Provider.of<AuthService>(context, listen: false);
      await auth.sendEmailVerification();
      setState(() {
        _emailMessage =
            'Verification link sent to $_email. Open your mail and click the link, then tap Verify below.';
      });
    } catch (_) {
      setState(() {
        _error = 'Could not send the email link. Try Resend.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSendingEmail = false;
        });
      }
    }
  }

  Future<void> _verifyEmail() async {
    setState(() {
      _isLoadingEmail = true;
      _error = '';
    });
    try {
      final AuthService auth =
          Provider.of<AuthService>(context, listen: false);
      final bool verified = await auth.refreshEmailVerified();
      if (!mounted) {
        return;
      }
      setState(() {
        _emailVerified = verified;
        if (verified) {
          _emailMessage = 'Email verified.';
        } else {
          _error =
              'Email is not verified yet. Click the link in your mail first, then tap Verify again.';
        }
      });
    } catch (_) {
      setState(() {
        _error = 'Could not check email verification. Try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingEmail = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Verify your account'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 8),
              const Text(
                'Verify your email to continue',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'We sent a verification link to your email. Click the link in your mail, then tap Verify below.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: const Color(0xFFF2F2F2),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'Email',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _email.isEmpty
                                      ? 'No email on this account. Sign up with an email first.'
                                      : _email,
                                  style:
                                      const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: (_isLoadingEmail || _emailVerified)
                                  ? null
                                  : _verifyEmail,
                              child: _isLoadingEmail
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _emailVerified ? 'Verified' : 'Verify',
                                    ),
                            ),
                          ),
                        ],
                      ),
                      if (_emailMessage.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(_emailMessage),
                      ],
                      if (_emailVerified) ...<Widget>[
                        const SizedBox(height: 8),
                        const Row(
                          children: <Widget>[
                            Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Verified',
                              style: TextStyle(color: Colors.green),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isSendingEmail ? null : _sendEmailLink,
                  child: const Text('Resend link'),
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
              if (_emailVerified)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      // If this page was pushed on top of Login/Sign Up,
                      // go back. If it is the AuthGate home page, pop
                      // does nothing and AuthGate opens Home by itself
                      // when it sees emailVerified is true.
                      Navigator.of(context).maybePop();
                    },
                    child: const Text('Continue to Home'),
                  ),
                )
              else
                const Text(
                  'Home will open only after your email is verified.',
                  style: TextStyle(color: Colors.grey),
                ),
            ],
          ),
        ),
      ),
    );
  }
}