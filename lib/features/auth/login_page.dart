import 'package:flutter/material.dart';
import '../home/main_navigation.dart';
import '../profile/profile_setup_page.dart';
import '../admin/admin_dashboard_page.dart';
import 'auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../shared/widgets/app_toast.dart';

class LoginPage extends StatefulWidget {
  static const String routeName = '/login';

  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInOrSignUp() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      AppToast.show(
        context,
        message: 'กรุณากรอกอีเมลให้ถูกต้อง',
        type: AppToastType.warning,
      );
      return;
    }

    if (password.length < 6) {
      AppToast.show(
        context,
        message: 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร',
        type: AppToastType.warning,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await AuthService.instance.signInOrSignUpWithEmailPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;

      switch (result) {
        case AuthFlowResult.signedIn:
          // เช็ค role ก่อน route
          final role = await AuthService.instance.getUserRole();
          
          if (!mounted) return;

          if (role == 'admin') {
            // แอดมิน → ไปหน้า Admin Dashboard
            AppToast.show(
              context,
              message: 'เข้าสู่ระบบสำเร็จ (Admin)',
              type: AppToastType.success,
            );
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
              (route) => false,
            );
          } else {
            // ลูกค้าทั่วไป → ไปหน้า Home
            AppToast.show(
              context,
              message: 'เข้าสู่ระบบสำเร็จ',
              type: AppToastType.success,
            );
            Navigator.pushNamedAndRemoveUntil(
              context,
              MainNavigation.routeName,
              (route) => false,
            );
          }
          break;
        case AuthFlowResult.signedUpAndNeedsProfile:
          AppToast.show(
            context,
            message: 'สมัครสำเร็จ กรุณากรอกข้อมูลโปรไฟล์ต่อ',
            type: AppToastType.success,
          );
          Navigator.pushReplacementNamed(context, ProfileSetupPage.routeName);
          break;
      }
    } on AuthException catch (err) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: err.message,
        type: AppToastType.error,
      );
    } catch (err) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'ดำเนินการไม่สำเร็จ กรุณาลองใหม่อีกครั้ง',
        type: AppToastType.error,
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// 🔙 Back (ตำแหน่งเดียวกับ OTP เป๊ะ)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),

              const SizedBox(height: 60),

              const Text(
                'เข้าสู่ระบบ',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              const Text(
                'กรอกอีเมลและรหัสผ่าน เพื่อเข้าสู่ระบบหรือสมัครสมาชิก',
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),

              const SizedBox(height: 32),

              const Text('อีเมล', style: TextStyle(fontSize: 14)),

              const SizedBox(height: 8),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'yourname@example.com',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              const Text('รหัสผ่าน', style: TextStyle(fontSize: 14)),

              const SizedBox(height: 8),

              TextField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'อย่างน้อย 6 ตัวอักษร',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1CA7A6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isLoading ? null : _signInOrSignUp,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'เข้าสู่ระบบ / สมัครสมาชิก',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'ถ้ายังไม่มีบัญชี ระบบจะสมัครให้โดยอัตโนมัติ',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),

              /// ดันพื้นที่ว่างลงล่าง (เหมือน OTP)
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
