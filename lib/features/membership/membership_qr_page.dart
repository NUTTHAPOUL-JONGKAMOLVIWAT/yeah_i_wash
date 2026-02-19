import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/auth_service.dart';
import '../../core/supabase_client.dart';

class MembershipQrPage extends StatefulWidget {
  const MembershipQrPage({super.key});

  @override
  State<MembershipQrPage> createState() => _MembershipQrPageState();
}

class _MembershipQrPageState extends State<MembershipQrPage> {
  Map<String, dynamic>? _profileData;
  User? _user;
  bool _isLoading = true;
  StreamSubscription<List<Map<String, dynamic>>>? _profileSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _redemptionsSubscription;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _redemptions = [];
  int _computedPoints = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
    final userId = AuthService.instance.currentUser()?.id;
    if (userId != null) {
      _profileSubscription = SupabaseManager.client
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', userId)
          .listen((rows) {
        final profile = rows.isNotEmpty ? rows.first : null;
        if (mounted) {
          setState(() {
            _profileData = profile;
            _isLoading = false;
          });
        }
      });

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
    _profileSubscription?.cancel();
    _historySubscription?.cancel();
    _redemptionsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    final user = AuthService.instance.currentUser();
    final profile = await AuthService.instance.getMyProfile();

    print('📋 Profile Data: $profile');
    print('🔑 membership_number: ${profile?['membership_number']}');

    if (mounted) {
      setState(() {
        _user = user;
        _profileData = profile;
        _isLoading = false;
      });
    }
  }

  String get _userName {
    if (_profileData == null) return 'ผู้ใช้งาน';

    final firstName =
        _profileData!['first_name'] ?? _profileData!['firstName'] ?? '';
    final lastName =
        _profileData!['last_name'] ?? _profileData!['lastName'] ?? '';

    if (firstName.isEmpty && lastName.isEmpty) {
      return 'ผู้ใช้งาน';
    }

    return '$firstName $lastName'.trim();
  }

  String get _membershipId {
    if (_profileData == null) return 'YIW-0000-000000';

    try {
      // อ่าน membership_number จากฐานข้อมูล
      final membershipNumber = _profileData!['membership_number'] as String?;
      if (membershipNumber != null && membershipNumber.isNotEmpty) {
        print('✅ QR Data: $membershipNumber');
        return membershipNumber;
      }
      // Fallback ถ้าไม่มี membership_number
      print('⚠️ membership_number is empty/null');
      return 'YIW-0000-000000';
    } catch (e) {
      print('❌ Error in _membershipId: $e');
      return 'YIW-0000-ERROR';
    }
  }

  String get _memberSince {
    if (_user?.createdAt == null) return 'ม.ค. 2024';

    try {
      final date = DateTime.parse(_user!.createdAt);
      final months = [
        'ม.ค.',
        'ก.พ.',
        'มี.ค.',
        'เม.ย.',
        'พ.ค.',
        'มิ.ย.',
        'ก.ค.',
        'ส.ค.',
        'ก.ย.',
        'ต.ค.',
        'พ.ย.',
        'ธ.ค.',
      ];

      final thaiYear = date.year + 543;
      return '${months[date.month - 1]} $thaiYear';
    } catch (e) {
      return 'ม.ค. 2024';
    }
  }

  int get _points {
    return _computedPoints;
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
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),

      appBar: AppBar(
        backgroundColor: const Color(0xFF1CA7A6),
        automaticallyImplyLeading: false,
        centerTitle: true,
        elevation: 0,
        title: const Text(
          "บัตรสมาชิก",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1CA7A6)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 12),

                  const Text(
                    "บัตรสมาชิก",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    "แสดงรหัสนี้ที่เคาน์เตอร์เพื่อใช้บริการ",
                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 24),

                  /// 🤍 Main Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        /// 👤 Profile
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: const Color(0xFF1CA7A6),
                              backgroundImage: _profileData?['avatar'] != null
                                  ? AssetImage(_profileData!['avatar'])
                                  : null,
                              child: _profileData?['avatar'] == null
                                  ? const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _userName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "สมาชิกตั้งแต่ $_memberSince",
                                    style: const TextStyle(
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        /// 🔳 QR Code
                        if (_user != null)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.grey.shade200,
                                width: 2,
                              ),
                            ),
                            child: QrImageView(
                              data: _membershipId,
                              version: QrVersions.auto,
                              size: 200,
                              backgroundColor: Colors.white,
                              errorCorrectionLevel: QrErrorCorrectLevel.H,
                            ),
                          )
                        else
                          Container(
                            width: 230,
                            height: 230,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Center(
                              child: Text(
                                "QR CODE",
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          ),

                        const SizedBox(height: 20),

                        const Text(
                          "หมายเลขสมาชิก",
                          style: TextStyle(color: Colors.black54),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          _membershipId,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 24),

                        /// 🎁 Points Box
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDF4E5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.orange),
                          ),
                          child: Column(
                            children: [
                              const Text("คะแนนสะสม"),
                              const SizedBox(height: 8),
                              Text(
                                "$_points แต้ม",
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// 💡 วิธีใช้งาน
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFF3F5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1CA7A6)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "💡 วิธีใช้งาน",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text("• แสดง QR Code นี้ต่อพนักงาน"),
                        Text("• พนักงานจะสแกนเพื่อยืนยันการใช้บริการ"),
                        Text("• รับคะแนนสะสมอัตโนมัติทุกครั้งที่ใช้"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
