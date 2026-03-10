import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/app_auth_guard_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/widgets/app_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _identifier = TextEditingController(); // phone or email
  final _password = TextEditingController();
  final _companyCode = TextEditingController();

  bool _obscure = true;
  bool _loading = false;
  bool _routeHintShown = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _companyCode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeHintShown) return;
    _routeHintShown = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(args)),
        );
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);

    try {
      final identifier = _identifier.text.trim();
      final password = _password.text;
      final enteredCode = _companyCode.text.trim();

      if (identifier.isEmpty || password.isEmpty) {
        throw const AuthException('Missing credentials');
      }

      // 1. Authentification standard
      final AuthResponse res = await SupabaseService.client.auth.signInWithPassword(
        email: identifier,
        password: password,
      );

      final user = res.user;
      if (user == null) throw const AuthException('User not found');

      final access = await AppAuthGuardService().validateProviderAppAccess();
      if (!access.allowed) {
        await SupabaseService.client.auth.signOut();
        throw AuthException(
          access.message ?? 'Compte non autorise dans cette application.',
        );
      }
      final bool isFirstLogin = access.isFirstLogin;
      final String? actualCode = access.companyCode;

      if (actualCode == null) {
        await SupabaseService.client.auth.signOut();
        throw const AuthException(
          'Erreur de configuration : aucun Garage lié à ce compte. Contactez l\'admin.',
        );
      }

      // Comparaison insensible à la casse
      if (actualCode.toUpperCase() != enteredCode.toUpperCase()) {
        await SupabaseService.client.auth.signOut();
        throw const AuthException(
          'Le Code Entreprise ne correspond pas à ce compte.',
        );
      }

      if (isFirstLogin) {
        if (!mounted) return;
        final changed = await _showForceChangePassword(context);
        if (!changed) {
          await SupabaseService.client.auth.signOut();
          return;
        }
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } on AuthException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: ${error.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _showForceChangePassword(BuildContext context) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool loading = false;
    String? error;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInternalState) => Container(
          padding: EdgeInsets.fromLTRB(
            20,
            24,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 32,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'First Connection',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                'For security reasons, you must change your temporary password before continuing.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 20),
              AppButton(
                text: 'Update & Start',
                loading: loading,
                onTap: () async {
                  final p1 = passCtrl.text;
                  final p2 = confirmCtrl.text;
                  if (p1.length < 6) {
                    setInternalState(() => error = 'Password too short (min 6)');
                    return;
                  }
                  if (p1 != p2) {
                    setInternalState(() => error = 'Passwords do not match');
                    return;
                  }

                  setInternalState(() {
                    loading = true;
                    error = null;
                  });

                  try {
                    // 1. Update Password in Supabase Auth
                    await SupabaseService.client.auth.updateUser(
                      UserAttributes(password: p1),
                    );

                    // 2. Set is_first_login to false in profiles
                    await SupabaseService.client
                        .from('profiles')
                        .update({'is_first_login': false}).eq(
                      'id',
                      SupabaseService.client.auth.currentUser!.id,
                    );

                    if (!ctx.mounted) return;
                    Navigator.pop(ctx, true);
                  } catch (e) {
                    setInternalState(() {
                      loading = false;
                      error = 'Update failed. Try again.';
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel & Sign out'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ Banner: Logo (left) | Service Provider (center) | Icon (right)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .04),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo on the left
                    Image.asset(
                      'assets/logo.png',
                      height: 42,
                      width: 42,
                      fit: BoxFit.contain,
                    ),

                    // Center title
                    Expanded(
                      child: Center(
                        child: Text(
                          'Service Provider',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),

                    // Icon on the right
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_shipping_rounded,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              const Text(
                'Sign in',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in to receive nearby jobs and manage your earnings.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _identifier,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Phone or Email',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.length < 4) {
                          return 'Password is too short';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _companyCode,
                      decoration: const InputDecoration(
                        labelText: 'Company Code',
                        prefixIcon: Icon(Icons.verified_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Company Code is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.forgotPassword,
                        ),
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    AppButton(
                      text: 'Sign in',
                      onTap: _submit,
                      loading: _loading,
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline_rounded),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'The Service Provider account is linked to a company through the Company Code.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
