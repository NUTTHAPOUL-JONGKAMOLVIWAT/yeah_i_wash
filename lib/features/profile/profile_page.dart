import 'dart:async';
import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import 'preferred_branch_page.dart';
import '../../core/supabase_client.dart';

const int _silverThreshold = 100;
const int _goldThreshold = 300;
const int _platinumThreshold = 600;

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _notificationEnabled = true;
  Stream<List<Map<String, dynamic>>>? _profileStream;
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _redemptionsSubscription;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _redemptions = [];
  int _computedPoints = 0;

  @override
  void initState() {
    super.initState();
    final userId = AuthService.instance.currentUser()?.id;
    if (userId != null) {
      _profileStream = SupabaseManager.client
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', userId);

      _historySubscription = SupabaseManager.client
          .from('service_history')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .listen((rows) {
        _history = rows.map((row) => Map<String, dynamic>.from(row)).toList();
        _recalculatePoints();
      });

      _redemptionsSubscription = SupabaseManager.client
          .from('rewards_redemptions')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .listen((rows) {
        _redemptions =
            rows.map((row) => Map<String, dynamic>.from(row)).toList();
        _recalculatePoints();
      });
    }
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _redemptionsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _goToPreferredBranchPage(String currentBranch) async {
    final result = await Navigator.pushNamed(
      context,
      PreferredBranchPage.routeName,
      arguments: currentBranch,
    );

    if (result == true) {
      setState(() {
        // Stream will push fresh profile data after update.
      });
    }
  }

  void _logout() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login', // ต้องมี route นี้ใน main.dart
      (route) => false,
    );
  }

  void _showPolicyDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text("ข้อกำหนดและนโยบาย"),
          content: const SingleChildScrollView(
            child: Text("""
1. การใช้บริการ
ผู้ใช้งานต้องปฏิบัติตามกฎของสถานที่
และไม่ใช้เครื่องซัก/อบในลักษณะที่ก่อให้เกิดความเสียหาย

2. คะแนนสะสม
คะแนนสะสมมีอายุ 1 ปีนับจากวันที่ได้รับ
ไม่สามารถแลกเปลี่ยนหรือโอนเป็นเงินสดได้

3. ความเป็นส่วนตัว
ข้อมูลส่วนบุคคลจะถูกเก็บรักษา
และใช้เพื่อวัตถุประสงค์ในการให้บริการเท่านั้น

4. การเปลี่ยนแปลงเงื่อนไข
บริษัทขอสงวนสิทธิ์ในการแก้ไขเงื่อนไข
โดยไม่ต้องแจ้งให้ทราบล่วงหน้า
              """, style: TextStyle(height: 1.5)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "ปิด",
                style: TextStyle(color: Color(0xFF1CA7A6)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAvatarWidget(String? avatar) {
    if (avatar != null && avatar.startsWith('assets/')) {
      return ClipOval(
        child: Image.asset(avatar, fit: BoxFit.cover, width: 80, height: 80),
      );
    }

    return const Icon(Icons.person, size: 40, color: Colors.white);
  }

  void _recalculatePoints() {
    final earned = _history.fold<int>(0, (total, row) {
      final value = row['points_earned'] ?? 0;
      if (value is int) return total + value;
      return total + (int.tryParse(value.toString()) ?? 0);
    });

    final spent = _redemptions.fold<int>(0, (total, row) {
      final value = row['points_spent'] ?? 0;
      if (value is int) return total + value;
      return total + (int.tryParse(value.toString()) ?? 0);
    });

    final nextPoints = earned - spent;
    if (mounted) {
      setState(() {
        _computedPoints = nextPoints < 0 ? 0 : nextPoints;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser();

    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),

      appBar: AppBar(
        backgroundColor: const Color(0xFF1CA7A6),
        automaticallyImplyLeading: false,
        centerTitle: true,
        elevation: 0,
        title: const Text(
          "โปรไฟล์",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _profileStream,
        builder: (context, snapshot) {
          final profiles = snapshot.data ?? const [];
          final profile = profiles.isNotEmpty ? profiles.first : null;
          final firstName =
              (profile?['first_name'] ?? profile?['firstName'] ?? '')
                  .toString()
                  .trim();
          final middleName =
              (profile?['middle_name'] ?? profile?['middleName'] ?? '')
                  .toString()
                  .trim();
          final lastName = (profile?['last_name'] ?? profile?['lastName'] ?? '')
              .toString()
              .trim();
          final fullName = [
            firstName,
            middleName,
            lastName,
          ].where((part) => part.isNotEmpty).join(' ');
          final phone = (profile?['phone'] ?? profile?['phone_number'] ?? '-')
              .toString();
          final email = (profile?['email'] ?? user?.email ?? '-').toString();
          final avatar = (profile?['avatar'] ?? '').toString();
          final preferredBranch =
              (profile?['preferred_branch'] ?? 'ยังไม่ได้เลือกสาขาประจำ')
                  .toString();
          final createdAtRaw = (profile?['created_at'] ?? '').toString();
          final createdAtLabel = createdAtRaw.isNotEmpty
              ? 'สมาชิกตั้งแต่ ${createdAtRaw.substring(0, 10)}'
              : 'สมาชิกใหม่';
            final tierInfo = _buildTierInfo(_computedPoints);

          if (snapshot.connectionState == ConnectionState.waiting &&
              profile == null) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF1CA7A6)),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// USER INFO
                Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF1CA7A6),
                      ),
                      child: _buildAvatarWidget(avatar.isEmpty ? null : avatar),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName.isEmpty ? 'ยังไม่ระบุชื่อ' : fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          createdAtLabel,
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                /// CONTACT CARD
                _CardContainer(
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.phone,
                        title: "เบอร์โทรศัพท์",
                        value: phone,
                      ),
                      const Divider(),
                      _InfoRow(icon: Icons.email, title: "อีเมล", value: email),
                      const Divider(),
                      _InfoRow(
                        icon: Icons.location_on,
                        title: "สาขาประจำ",
                        value: preferredBranch,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                /// MEMBER STATUS
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "สถานะสมาชิก",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tierInfo.currentLabel,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          Text(
                            tierInfo.nextLabel,
                            style: const TextStyle(color: Colors.orange),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: tierInfo.progress,
                        backgroundColor: Colors.orange.shade100,
                        color: Colors.orange,
                        minHeight: 8,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  "การตั้งค่า",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 12),

                _CardContainer(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.notifications),
                        title: const Text("การแจ้งเตือน"),
                        trailing: Switch(
                          value: _notificationEnabled,
                          onChanged: (value) {
                            setState(() {
                              _notificationEnabled = value;
                            });
                          },
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.location_on),
                        title: const Text("เปลี่ยนสาขาประจำ"),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _goToPreferredBranchPage(preferredBranch),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  "ช่วยเหลือ",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 12),

                _CardContainer(
                  child: Column(
                    children: [
                      const ListTile(
                        leading: Icon(Icons.help_outline),
                        title: Text("ศูนย์ช่วยเหลือ"),
                        subtitle: Text(
                          "Coming soon",
                          style: TextStyle(color: Colors.black54),
                        ),
                        trailing: Icon(Icons.arrow_forward_ios, size: 16),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.description),
                        title: const Text("ข้อกำหนดและนโยบาย"),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: _showPolicyDialog,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                /// LOGOUT BUTTON
                GestureDetector(
                  onTap: _logout,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      "ออกจากระบบ",
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Center(
                  child: Text(
                    "เวอร์ชัน 1.0.0",
                    style: TextStyle(color: Colors.black45),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TierInfo {
  final String currentLabel;
  final String nextLabel;
  final double progress;

  const _TierInfo({
    required this.currentLabel,
    required this.nextLabel,
    required this.progress,
  });
}

extension on _ProfilePageState {
  _TierInfo _buildTierInfo(int points) {
    if (points >= _platinumThreshold) {
      return _TierInfo(
        currentLabel: 'สมาชิกแพลทินัม',
        nextLabel: 'แต้มสูงสุดแล้ว',
        progress: 1.0,
      );
    }

    if (points >= _goldThreshold) {
      final remaining = _platinumThreshold - points;
      return _TierInfo(
        currentLabel: 'สมาชิกทอง',
        nextLabel: 'อีก $remaining แต้ม → สมาชิกแพลทินัม',
        progress: points / _platinumThreshold,
      );
    }

    if (points >= _silverThreshold) {
      final remaining = _goldThreshold - points;
      return _TierInfo(
        currentLabel: 'สมาชิกเงิน',
        nextLabel: 'อีก $remaining แต้ม → สมาชิกทอง',
        progress: points / _goldThreshold,
      );
    }

    final remaining = _silverThreshold - points;
    return _TierInfo(
      currentLabel: 'สมาชิกทั่วไป',
      nextLabel: 'อีก $remaining แต้ม → สมาชิกเงิน',
      progress: points / _silverThreshold,
    );
  }
}

class _CardContainer extends StatelessWidget {
  final Widget child;

  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1CA7A6)),
      title: Text(title, style: const TextStyle(color: Colors.black54)),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
