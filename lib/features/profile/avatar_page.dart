import 'package:flutter/material.dart';
import '../home/main_navigation.dart';
import '../auth/auth_service.dart';
import '../../shared/widgets/app_toast.dart';

class AvatarPage extends StatefulWidget {
  static const String routeName = '/avatar';

  const AvatarPage({super.key});

  @override
  State<AvatarPage> createState() => _AvatarPageState();
}

class _AvatarPageState extends State<AvatarPage> {
  int _currentIndex = 0;
  bool _isSaving = false;

  final List<String> _avatars = [
    'assets/avatars/hamster1.png',
    'assets/avatars/hamster2.png',
    'assets/avatars/hamster3.png',
    'assets/avatars/hamster4.png',
  ];

  Future<void> _finish() async {
    if (_isSaving) return;

    final selectedAvatar = _avatars[_currentIndex];

    final args = ModalRoute.of(context)?.settings.arguments;
    Map<String, dynamic>? profileData;
    if (args != null && args is Map<String, dynamic>) profileData = args;

    if (profileData == null) {
      AppToast.show(
        context,
        message: 'ไม่พบข้อมูลโปรไฟล์ กรุณากรอกข้อมูลใหม่',
        type: AppToastType.error,
      );
      return;
    }

    profileData['avatar'] = selectedAvatar;

    setState(() {
      _isSaving = true;
    });

    try {
      await AuthService.instance.saveProfile(profileData);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, MainNavigation.routeName);
    } catch (err) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'ไม่สามารถบันทึกรายละเอียดโปรไฟล์: ${err.toString()}',
        type: AppToastType.error,
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),
      body: SafeArea(
        child: Column(
          children: [
            /// 🔙 Back
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              "Change Profile Photo",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 32),

            /// 🔵 Main Preview (วงใหญ่)
            Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF1CA7A6), width: 4),
              ),
              child: ClipOval(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Image.asset(
                    _avatars[_currentIndex],
                    key: ValueKey(_avatars[_currentIndex]),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),

            /// 🔵 Avatar Selector
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _avatars.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final selected = _currentIndex == index;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      scale: selected ? 1.08 : 1,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF1CA7A6)
                                : Colors.grey.shade300,
                            width: 3,
                          ),
                          boxShadow: selected
                              ? const [
                                  BoxShadow(
                                    color: Color(0x331CA7A6),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            _avatars[index],
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            /// 🔘 Dot Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _avatars.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentIndex == index ? 18 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentIndex == index
                        ? const Color(0xFF1CA7A6)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            const Spacer(),

            /// 🔵 Next Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1CA7A6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: _isSaving ? null : _finish,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          "เริ่มต้นใช้งาน",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
