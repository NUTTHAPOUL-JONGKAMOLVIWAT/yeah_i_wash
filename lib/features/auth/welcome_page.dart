import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'login_page.dart';
import '../onboarding/legal_page.dart';

class WelcomePage extends StatelessWidget {
  static const String routeName = '/welcome';

  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [

          /// 🔵 Background image (เต็มจอ)
          Positioned.fill(
            child: Image.asset(
              "assets/welcome_bg.png",
              fit: BoxFit.cover,
            ),
          ),

          /// 🔵 Logo วงกลมลอยด้านบน
          Positioned(
            top: 80,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF1CA7A6),
                    width: 6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    "assets/logo.png",
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),

          /// 🔵 กล่องขาวล่างสุด
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 28,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  /// 🔵 ปุ่มเข้าสู่ระบบ
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1CA7A6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          LoginPage.routeName,
                        );
                      },
                      child: const Text(
                        'เข้าสู่ระบบ / ลงทะเบียน',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  /// 🔵 PDPA Text (กดได้ + ขีดเส้นใต้)
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                      children: [

                        const TextSpan(
                          text:
                              'เมื่อคุณสมัครใช้งาน ถือว่าคุณยอมรับ ',
                        ),

                        TextSpan(
                          text: 'ข้อกำหนดการใช้งาน',
                          style: const TextStyle(
                            color: Color(0xFF1CA7A6),
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Navigator.pushNamed(
                                context,
                                TermsPage.routeName,
                              );
                            },
                        ),

                        const TextSpan(text: ' และ '),

                        TextSpan(
                          text: 'นโยบายความเป็นส่วนตัว',
                          style: const TextStyle(
                            color: Color(0xFF1CA7A6),
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Navigator.pushNamed(
                                context,
                                PrivacyPage.routeName,
                              );
                            },
                        ),

                        const TextSpan(text: ' ของ Yeah I Wash'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
