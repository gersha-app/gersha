import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _smsCodeController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isSignUp = false;
  bool _isPhoneAuth = false;
  String? _verificationId;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _smsCodeController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailSignIn() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final user = await AuthService.signInWithEmailAndPassword(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (mounted) {
          setState(() => _isLoading = false);
          if (user == null) {
            _showError('Sign in failed. Please check your credentials.');
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showError('Sign in failed: $e');
        }
      }
    }
  }

  Future<void> _handleEmailSignUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final user = await AuthService.signUpWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
        );
        if (mounted) {
          setState(() => _isLoading = false);
          if (user == null) {
            _showError('Sign up failed. Please try again.');
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showError('Sign up failed: $e');
        }
      }
    }
  }

  Future<void> _handlePhoneAuth() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      final phoneNumber = _phoneController.text.trim();
      final formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : '+91$phoneNumber';

      await AuthService.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        onCodeSent: (verificationId) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _verificationId = verificationId;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Code sent successfully'), backgroundColor: AppTheme.emeraldPrimary),
            );
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _isLoading = false);
            _showError(error);
          }
        },
      );
    }
  }

  Future<void> _handlePhoneVerify() async {
    if (_smsCodeController.text.trim().isEmpty) {
      _showError('Please enter the verification code');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final user = await AuthService.signInWithPhoneNumber(
        verificationId: _verificationId!,
        smsCode: _smsCodeController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
      );
      if (mounted) {
        setState(() => _isLoading = false);
        if (user == null) {
          _showError('Verification failed. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Verification failed: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Minimal Logo Header
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.emeraldLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.handshake_rounded,
                      size: 40,
                      color: AppTheme.emeraldPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  Text(
                    'Welcome to GERSHA',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.emeraldDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join the premier community marketplace',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Pill-shaped modern tab bar
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppTheme.pureWhite,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2)),
                        ],
                      ),
                      labelColor: AppTheme.emeraldDark,
                      unselectedLabelColor: Colors.grey.shade600,
                      labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      onTap: (index) {
                        setState(() {
                          _isPhoneAuth = index == 1;
                          _verificationId = null;
                          _smsCodeController.clear();
                        });
                      },
                      tabs: const [
                        Tab(text: 'Email'),
                        Tab(text: 'Phone'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Email Flow
                  if (!_isPhoneAuth) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: _isSignUp ? null : 0,
                      child: _isSignUp
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) => (value == null || !value.contains('@')) ? 'Valid email required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (value) => (value == null || value.length < 6) ? 'Min 6 characters required' : null,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : (_isSignUp ? _handleEmailSignUp : _handleEmailSignIn),
                      child: _isLoading 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => setState(() => _isSignUp = !_isSignUp),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.emeraldDark),
                      child: Text(_isSignUp ? 'Already have an account? Sign In' : "Don't have an account? Sign Up"),
                    ),
                  ],

                  // Phone Flow
                  if (_isPhoneAuth) ...[
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      enabled: _verificationId == null,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: '9876543210',
                        prefixIcon: Icon(Icons.phone_outlined),
                        prefixText: '+91 ',
                      ),
                      validator: (value) => (value == null || value.isEmpty) ? 'Phone required' : null,
                    ),
                    if (_verificationId != null) ...[
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _smsCodeController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        style: const TextStyle(fontSize: 24, letterSpacing: 16, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: '------',
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(vertical: 24),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : (_verificationId == null ? _handlePhoneAuth : _handlePhoneVerify),
                      child: _isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_verificationId == null ? 'Send Code' : 'Verify & Setup'),
                    ),
                    if (_verificationId != null) ...[
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => setState(() {
                          _verificationId = null;
                          _smsCodeController.clear();
                        }),
                        style: TextButton.styleFrom(foregroundColor: Colors.grey.shade600),
                        child: const Text('Change Phone Number'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
