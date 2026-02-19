import 'package:flutter/material.dart';

// pages
import 'home_page.dart';
import '../membership/membership_qr_page.dart';
import '../promotion/promotion_page.dart';
import '../activity/activity_page.dart';
import '../profile/profile_page.dart';

class MainNavigation extends StatefulWidget {
  static const String routeName = '/main';

  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    HomePage(),
    MembershipQrPage(),
    PromotionPage(),
    ActivityPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.cyan,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'หน้าแรก',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code),
            label: 'สมาชิก',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_offer),
            label: 'โปรโมชัน',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'กิจกรรม',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'โปรไฟล์',
          ),
        ],
      ),
    );
  }
}
