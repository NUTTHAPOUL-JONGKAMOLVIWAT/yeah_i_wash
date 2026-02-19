import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import '../auth/welcome_page.dart';
import '../home/main_navigation.dart';
import '../profile/profile_setup_page.dart';
import '../admin/admin_dashboard_page.dart';

class SplashPage extends StatefulWidget {
  static const routeName = '/';

  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _goNext();
  }

  Future<void> _goNext() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final isSignedIn = await AuthService.instance.checkSignedIn();
    if (!isSignedIn) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, WelcomePage.routeName);
      return;
    }

    final role = await AuthService.instance.getUserRole();
    if (!mounted) return;

    if (role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
      );
      return;
    }

    final profile = await AuthService.instance.getMyProfile();
    if (!mounted) return;

    if (profile == null) {
      Navigator.pushReplacementNamed(context, ProfileSetupPage.routeName);
      return;
    }

    Navigator.pushReplacementNamed(context, MainNavigation.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9F3F4),
      body: Stack(
        children: [

          /// Background Circles
          Positioned(top: 120, left: -40, child: _bgCircle(180)),
          Positioned(top: 250, right: -30, child: _bgCircle(120)),
          Positioned(bottom: 140, left: 40, child: _bgCircle(150)),
          Positioned(bottom: 70, right: 10, child: _bgCircle(110)),

          SafeArea(
            child: Column(
              children: [

                const Spacer(),

                /// Logo Circle
                Container(
                  width: 290,
                  height: 290,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF1CA7A6),
                      width: 6,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: ClipOval(
                      child: Image.asset(
                        "assets/logo.png",
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                /// Indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    _Dot(active: true),
                    _Dot(),
                    _Dot(),
                  ],
                ),

                const Spacer(),

                const Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Text(
                    "ซักผ้าง่าย สะดวก ทุกที่ ทุกเวลา",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bgCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF9FD6DA).withOpacity(0.25),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool active;
  const _Dot({this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? const Color(0xFF1CA7A6)
            : const Color(0xFF1CA7A6).withOpacity(0.3),
      ),
    );
  }
}