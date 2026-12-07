import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/google_sign_in_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkRedirectAuth();
    });
  }

  void _checkRedirectAuth() {
    final profile = ref.read(authProvider).userProfile;
    if (profile != null) {
      _navigateToDashboard(ref.read(authProvider).activeRole);
    }
  }

  void _navigateToDashboard(String role) {
    if (!mounted) return;
    if (role == 'perusahaan') {
      context.go('/perusahaan/dashboard');
    } else if (role == 'admin') {
      context.go('/admin/dashboard');
    } else {
      context.go('/peserta/dashboard');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon masukkan email dan password.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // 1. Cek apakah email sudah pernah terdaftar di Supabase
    final isRegistered = await ref.read(authServiceProvider).checkEmailRegistered(email);
    if (isRegistered == false) {
      if (mounted) setState(() => _isLoading = false);
      if (!mounted) return;
      _showMustRegisterDialog(email);
      return;
    }

    // 2. Jika sudah terdaftar (atau cek offline), lanjutkan login ke Supabase Auth
    final success = await ref.read(authProvider.notifier).login(email, password);

    if (success) {
      if (!mounted) return;
      _navigateToDashboard(ref.read(authProvider).activeRole);
    } else {
      if (!mounted) return;
      final errorMsg = ref.read(authProvider).errorMessage ?? 'Login gagal.';

      String displayError = 'Login gagal: $errorMsg';
      if (errorMsg.contains('Email not confirmed')) {
        displayError = 'Email belum dikonfirmasi di Supabase. Matikan opsi "Confirm email" di menu Authentication > Providers > Email pada Supabase Dashboard, atau cek kotak masuk/spam email Anda.';
      } else if (errorMsg.toLowerCase().contains('invalid login credentials')) {
        displayError = 'Email atau password salah. Jika Anda baru pertama kali menggunakan aplikasi, silakan daftar akun baru terlebih dahulu.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(displayError),
          backgroundColor: AppTheme.danger,
          duration: const Duration(seconds: 4),
        ),
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isGoogleLoading = true);
    final success = await ref.read(authProvider.notifier).loginWithGoogle();
    if (!mounted) return;
    if (!success) {
      final err = ref.read(authProvider).errorMessage ?? 'Google OAuth belum aktif di Supabase Dashboard.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login Google gagal: $err'),
          backgroundColor: AppTheme.danger,
          duration: const Duration(seconds: 4),
        ),
      );
    }
    setState(() => _isGoogleLoading = false);
  }

  void _showMustRegisterDialog(String email) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(LucideIcons.userPlus, color: AppTheme.primary, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Registrasi Diperlukan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          'Email "$email" belum terdaftar di sistem.\n\nUntuk pengguna yang pertama kali masuk, silakan lakukan registrasi satu kali terlebih dahulu. Setelah terdaftar, Anda dapat langsung login tanpa registrasi ulang.',
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/register?email=${Uri.encodeComponent(email)}');
            },
            icon: const Icon(LucideIcons.arrowRight, size: 15),
            label: const Text('Daftar Sekarang'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.userProfile != null && previous?.userProfile == null) {
        _navigateToDashboard(next.activeRole);
      }
    });

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgDark : const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          // Graffiti Office Background Wallpaper
          Positioned.fill(
            child: Image.asset(
              'assets/images/graffiti_office_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          const Color(0xFF0F050E).withValues(alpha: 0.85),
                          const Color(0xFF1E0C1C).withValues(alpha: 0.78),
                          const Color(0xFF0F050E).withValues(alpha: 0.90),
                        ]
                      : [
                          const Color(0xFFFFF0F5).withValues(alpha: 0.88),
                          const Color(0xFFFDF2F8).withValues(alpha: 0.80),
                          const Color(0xFFFFF0F5).withValues(alpha: 0.90),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // Theme Toggle Button in top right
          Positioned(
            top: 20,
            right: 24,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => ref.read(themeModeProvider.notifier).toggleTheme(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border(context)),
                    boxShadow: AppTheme.getCardShadow(context),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isDark ? LucideIcons.sun : LucideIcons.moon,
                        size: 16,
                        color: isDark ? Colors.amber : AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isDark ? 'Mode Terang' : 'Mode Gelap',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.text(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: BoxConstraints(maxWidth: isDesktop ? 960 : 480),
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border(context)),
                  boxShadow: AppTheme.getCardShadow(context),
                ),
                child: Row(
                  children: [
                // Left Brand Presentation Banner (Desktop only)
                if (isDesktop)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(48),
                      decoration: const BoxDecoration(
                        gradient: AppTheme.heroGradient,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          bottomLeft: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/images/app_icon.png',
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          const Text(
                            'Platform Terpadu\nProgram Magang',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Cari lowongan impian, daftar berkas secara terorganisir, dan pantau aktivitas harian magang dalam satu sistem terintegrasi.',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color(0xFFC7D2FE),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 36),
                          _featureItem(LucideIcons.search, 'Pencarian lowongan mudah & transparan'),
                          const SizedBox(height: 12),
                          _featureItem(LucideIcons.checkCircle, 'Pelacakan status pendaftaran real-time'),
                          const SizedBox(height: 12),
                          _featureItem(LucideIcons.clipboardCheck, 'Logbook & monitoring kegiatan terstruktur'),
                        ],
                      ),
                    ),
                  ),

                // Right Form Panel
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 48 : 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isDesktop) ...[
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.asset(
                                  'assets/images/app_icon.png',
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Magangin',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.text(context),
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                        Text(
                          'Masuk ke Akun',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.text(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Masukkan email dan password untuk masuk ke akun Anda:',
                          style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 24),

                        CustomTextField(
                          label: 'Email',
                          hint: 'nama@email.com',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(LucideIcons.mail, size: 18, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 18),
                        CustomTextField(
                          label: 'Password',
                          hint: '••••••••',
                          controller: _passwordController,
                          isPassword: true,
                          prefixIcon: const Icon(LucideIcons.lock, size: 18, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 24),

                        CustomButton(
                          text: 'Masuk Sekarang',
                          isLoading: _isLoading,
                          icon: LucideIcons.logIn,
                          width: double.infinity,
                          onPressed: _handleLogin,
                        ),
                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.22)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(LucideIcons.info, size: 16, color: AppTheme.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Baru pertama kali masuk? Wajib daftar akun terlebih dahulu. Jika sudah pernah mendaftar, langsung masuk dengan email dan password Anda.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary(context),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Divider Pemisah
                        Row(
                          children: [
                            Expanded(child: Divider(color: AppTheme.border(context), thickness: 1)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                'atau masuk dengan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.mutedText(context),
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: AppTheme.border(context), thickness: 1)),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Tombol Google Sign-In (Supabase OAuth Resmi)
                        GoogleSignInButton(
                          text: 'Masuk dengan Google',
                          isLoading: _isGoogleLoading,
                          onPressed: _handleGoogleLogin,
                        ),
                        const SizedBox(height: 20),

                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Belum punya akun? ', style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                              GestureDetector(
                                onTap: () => context.go('/register'),
                                child: const Text(
                                  'Daftar Akun Baru',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  ),
);
  }

  Widget _featureItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFF472B6), size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13)),
        ),
      ],
    );
  }
}
