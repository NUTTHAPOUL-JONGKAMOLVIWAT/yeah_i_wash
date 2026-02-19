import 'package:flutter/material.dart';
import 'package:yeah_i_wash/features/machine/washer_page.dart';
import 'package:yeah_i_wash/features/machine/dryer_page.dart';
import 'package:yeah_i_wash/features/auth/auth_service.dart';
import 'package:yeah_i_wash/features/profile/preferred_branch_page.dart';
import 'dart:async';
import '../../core/services/machine_service.dart';
import '../../shared/widgets/app_toast.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? _profileData;
  Map<String, dynamic>? _machinesSummary;
  int _monthlySpendingTotal = 0;
  int _monthlySpendingCount = 0;
  String _monthlySpendingLabel = '';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await AuthService.instance.getMyProfile();
    if (mounted) {
      setState(() {
        _profileData = profile;
      });
      
      // ถ้าไม่มี preferred_branch ให้เลือก
      if (profile?['preferred_branch'] == null || 
          (profile?['preferred_branch'] as String?)?.isEmpty == true) {
        if (mounted) {
          Navigator.pushNamed(
            context,
            PreferredBranchPage.routeName,
          ).then((_) {
            _loadProfile(); // โหลด profile ใหม่หลังเลือก
          });
        }
        return;
      }
      
      // โหลดเครื่องหลังโหลด profile เสร็จแล้ว
      _loadMachinesSummary();
      _loadMonthlySpending();
      
      // เริ่ม Timer สำหรับ realtime update ทุก 3 วินาที
      _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (mounted) {
          _loadMachinesSummary();
          _loadMonthlySpending();
        }
      });
    }
  }

  Future<void> _loadMonthlySpending() async {
    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) return;

    final now = DateTime.now();
    final label = _formatMonthLabel(now);

    final history = await MachineService.instance
        .getUserServiceHistory(userId: userId, limit: 200);

    int total = 0;
    int count = 0;

    for (final item in history) {
      final createdAtRaw = item['created_at']?.toString();
      if (createdAtRaw == null || createdAtRaw.isEmpty) {
        continue;
      }

      DateTime? createdAt;
      try {
        createdAt = DateTime.parse(createdAtRaw).toLocal();
      } catch (_) {
        continue;
      }

      if (createdAt.year != now.year || createdAt.month != now.month) {
        continue;
      }

      final amountBaht = item['amount_baht'];
      if (amountBaht is int) {
        total += amountBaht;
      } else if (amountBaht != null) {
        total += int.tryParse(amountBaht.toString()) ?? 0;
      } else {
        final amount = item['amount'];
        if (amount is num) {
          total += amount.round();
        } else if (amount != null) {
          total += (double.tryParse(amount.toString()) ?? 0).round();
        }
      }

      count += 1;
    }

    if (mounted) {
      setState(() {
        _monthlySpendingTotal = total;
        _monthlySpendingCount = count;
        _monthlySpendingLabel = label;
      });
    }
  }

  String _formatMonthLabel(DateTime date) {
    const months = [
      'มกราคม',
      'กุมภาพันธ์',
      'มีนาคม',
      'เมษายน',
      'พฤษภาคม',
      'มิถุนายน',
      'กรกฎาคม',
      'สิงหาคม',
      'กันยายน',
      'ตุลาคม',
      'พฤศจิกายน',
      'ธันวาคม',
    ];

    final monthName = months[date.month - 1];
    return '$monthName ${date.year}';
  }

  Future<void> _loadMachinesSummary() async {
    final branch = _preferredBranch ?? 'เชียงราย - เซ็นทรัลพลาซ่า'; // default branch
    print('DEBUG: Loading machines for branch: $branch');
    print('DEBUG: Preferred branch from profile: $_preferredBranch');
    final summary = await MachineService.instance
        .getMachinesSummary(branch: branch);
    if (mounted) {
      setState(() {
        _machinesSummary = summary;
        print('DEBUG: Washers: ${summary['washers']}, Dryers: ${summary['dryers']}');
      });
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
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

  String? get _preferredBranch {
    return _profileData?['preferred_branch'];
  }

  Future<void> _ensureBranchThen(VoidCallback onReady) async {
    final branch = _preferredBranch;
    if (branch != null && branch.isNotEmpty) {
      onReady();
      return;
    }

    final result = await Navigator.pushNamed(
      context,
      PreferredBranchPage.routeName,
    );

    if (!mounted) return;

    if (result == true) {
      await _loadProfile();
      final updatedBranch = _preferredBranch;
      if (updatedBranch != null && updatedBranch.isNotEmpty) {
        onReady();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),

      appBar: AppBar(
        backgroundColor: const Color(0xFF1CA7A6),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          "หน้าแรก",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// 🔷 Greeting Bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1CA7A6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "สวัสดี ✨",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (_preferredBranch != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final result = await Navigator.pushNamed(
                          context,
                          PreferredBranchPage.routeName,
                          arguments: _preferredBranch,
                        );
                        if (result == true) {
                          _loadProfile();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _preferredBranch!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            /// 🔷 Machine Cards (กดได้)
            Row(
              children: [
                Expanded(
                  child: _machineCard(
                    title: "เครื่องซักผ้า",
                    subtitle: "Washing Machine",
                    available: _machinesSummary != null
                        ? "${_machinesSummary!['washers']['available']} เครื่องว่าง"
                        : "- เครื่องว่าง",
                    color: const Color(0xFF1CA7A6),
                    icon: Icons.local_laundry_service,
                    onTap: () {
                      _ensureBranchThen(() {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                WasherPage(branch: _preferredBranch),
                          ),
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _machineCard(
                    title: "เครื่องอบผ้า",
                    subtitle: "Dryer Machine",
                    available: _machinesSummary != null
                        ? "${_machinesSummary!['dryers']['available']} เครื่องว่าง"
                        : "- เครื่องว่าง",
                    color: const Color(0xFFFF7043),
                    icon: Icons.wind_power,
                    onTap: () {
                      _ensureBranchThen(() {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DryerPage(branch: _preferredBranch),
                          ),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            /// 🔷 Spending Summary
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "ค่าใช้จ่ายเดือนนี้",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _monthlySpendingLabel,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "฿$_monthlySpendingTotal",
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1CA7A6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 16,
                        color: Colors.green.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "ใช้บริการ $_monthlySpendingCount ครั้ง",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            /// 🔷 Services Menu
            const Text(
              "บริการของเร 📋",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            _serviceItem(
              icon: Icons.local_laundry_service,
              title: "ซักผ้า",
              description:
                  "ขนาด 10/14/20 kg • น้ำเย็น/อุ่น/ร้อน",
              price:
                  "10kg: ฿50/60/70\n14kg: ฿60/70/80\n20kg: ฿70/80/90",
              onTap: () {
                _ensureBranchThen(() {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WasherPage(branch: _preferredBranch),
                    ),
                  );
                });
              },
            ),

            const SizedBox(height: 12),

            _serviceItem(
              icon: Icons.wind_power,
              title: "อบผ้า",
              description: "อบผ้าแห้งสนิท ไม่เสียรูปทรง",
              price: "10kg: ฿40/30นาที\n14kg: ฿50/30นาที\n20kg: ฿60/30นาที",
              onTap: () {
                _ensureBranchThen(() {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DryerPage(branch: _preferredBranch),
                    ),
                  );
                });
              },
            ),

            const SizedBox(height: 12),

            _serviceItem(
              icon: Icons.dry_cleaning,
              title: "ซักแห้ง",
              description: "บริการซักแห้งสำหรับผ้าพิเศษ",
              price: "เริ่ม ฿80",
              onTap: () {
                AppToast.show(
                  context,
                  message: 'บริการนี้กำลังพัฒนา',
                  type: AppToastType.info,
                );
              },
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  /// 🔷 Service Item
  Widget _serviceItem({
    required IconData icon,
    required String title,
    required String description,
    required String price,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1CA7A6).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF1CA7A6), size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1CA7A6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🔷 Machine Card Widget
  Widget _machineCard({
    required String title,
    required String subtitle,
    required String available,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(subtitle, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              Text(available, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
