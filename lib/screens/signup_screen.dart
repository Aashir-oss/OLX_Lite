import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_navigator.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import 'location_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  String _city = 'Multan';
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _showPassword = false;
  bool _showConfirm = false;
  String _error = '';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  List<String> get _cities {
    return LocationService.cities
        .where((String city) => city != 'All Pakistan')
        .toList();
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please login instead.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email sign-up is not enabled. Enable Email/Password in Firebase Auth.';
      case 'network-request-failed':
        return 'No internet connection. Check internet and try again.';
      default:
        return e.message ?? 'Sign up failed. Please try again.';
    }
  }

  Future<void> _signUp() async {
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim().toLowerCase();
    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text;
    final String confirm = _confirmController.text;
    if (name.isEmpty) {
      setState(() {
        _error = 'Please enter your name.';
      });
      return;
    }
    final int atIndex = email.indexOf('@');
    final bool emailOk = email.isNotEmpty &&
        atIndex > 0 &&
        email.indexOf('.', atIndex) > atIndex + 1;
    if (!emailOk) {
      setState(() {
        _error =
            'Please enter a valid email address. Email is required to create an account.';
      });
      return;
    }
    final String phoneDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (phoneDigits.isNotEmpty) {
      final bool isLocal =
          phoneDigits.length == 11 && phoneDigits.startsWith('03');
      final bool isIntl =
          phoneDigits.length == 12 && phoneDigits.startsWith('92');
      if (!isLocal && !isIntl) {
        setState(() {
          _error =
              'Phone number must be 11 digits like 03001234567, or +92xxxxxxxxxx, not longer and not shorter.';
        });
        return;
      }
    }
    if (password.length < 6) {
      setState(() {
        _error = 'Password must be at least 6 characters.';
      });
      return;
    }
    if (password != confirm) {
      setState(() {
        _error = 'Passwords do not match.';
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
      await auth.signUp(
        name: name,
        email: email,
        password: password,
        phone: phone,
        city: _city,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = _friendlyError(e);
      });
    } catch (_) {
      setState(() {
        _error = 'Sign up failed. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signUpWithGoogle() async {
    setState(() {
      _isGoogleLoading = true;
      _error = '';
    });
    try {
      final AuthService auth =
          Provider.of<AuthService>(context, listen: false);
      final User? user = await auth.signInWithGoogle();
      if (user == null) {
        return;
      }
      final UserModel? model = await auth.getCurrentUserModel();
      if (model == null) {
        final String? chosen =
            await appNavigatorKey.currentState?.push<String>(
          MaterialPageRoute<String>(
            builder: (BuildContext context) =>
                const LocationScreen(currentCity: 'Multan'),
          ),
        );
        await auth.completeGoogleProfile(city: chosen ?? 'Multan');
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = _friendlyError(e);
      });
    } catch (_) {
      setState(() {
        _error =
            'Google sign-in failed. Make sure Google is enabled in Firebase Auth, then try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
        });
      }
    }
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppTheme.textGrey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Create account'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: 8),
            const Text(
              'OLX Lite',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Create your account',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Join OLX Lite to buy and sell near you.',
              style: TextStyle(color: AppTheme.textGrey),
            ),
            const SizedBox(height: 32),
            _label('FULL NAME'),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(),
            ),
            const SizedBox(height: 20),
            _label('EMAIL (REQUIRED)'),
            const SizedBox(height: 8),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(),
            ),
            const SizedBox(height: 20),
            _label('PHONE (OPTIONAL)'),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 13,
              decoration: const InputDecoration(
                counterText: '',
              ),
            ),
            const SizedBox(height: 20),
            _label('CITY'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _city,
              decoration: const InputDecoration(),
              items: _cities
                  .map(
                    (String city) => DropdownMenuItem<String>(
                      value: city,
                      child: Text(city),
                    ),
                  )
                  .toList(),
              onChanged: (String? value) {
                if (value != null) {
                  setState(() {
                    _city = value;
                  });
                }
              },
            ),
            const SizedBox(height: 20),
            _label('PASSWORD'),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: AppTheme.textGrey,
                  ),
                  onPressed: () {
                    setState(() {
                      _showPassword = !_showPassword;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            _label('CONFIRM PASSWORD'),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmController,
              obscureText: !_showConfirm,
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  icon: Icon(
                    _showConfirm ? Icons.visibility_off : Icons.visibility,
                    color: AppTheme.textGrey,
                  ),
                  onPressed: () {
                    setState(() {
                      _showConfirm = !_showConfirm;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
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
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _signUp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Create account',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: const <Widget>[
                Expanded(
                  child: Divider(color: AppTheme.borderGrey),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR',
                    style: TextStyle(color: AppTheme.textGrey),
                  ),
                ),
                Expanded(
                  child: Divider(color: AppTheme.borderGrey),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _isGoogleLoading ? null : _signUpWithGoogle,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isGoogleLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'G',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                label: const Text(
                  'Continue with Google',
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Text(
                  'Already have an account? ',
                  style: TextStyle(color: AppTheme.textGrey),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}