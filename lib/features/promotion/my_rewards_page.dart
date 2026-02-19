import 'dart:async';
import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import '../../core/supabase_client.dart';
import 'reward_ticket_page.dart';

class MyRewardsPage extends StatefulWidget {
  static const String routeName = '/my-rewards';

  const MyRewardsPage({super.key});

  @override
  State<MyRewardsPage> createState() => _MyRewardsPageState();
}

class _MyRewardsPageState extends State<MyRewardsPage> {
  StreamSubscription<List<Map<String, dynamic>>>? _redemptionsSubscription;
  List<Map<String, dynamic>> _redemptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) {
      _isLoading = false;
      return;
    }

    _redemptionsSubscription = SupabaseManager.client
        .from('rewards_redemptions')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .listen((rows) {
      if (mounted) {
        setState(() {
          _redemptions = rows.map((row) => Map<String, dynamic>.from(row)).toList();
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _redemptionsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = AuthService.instance.currentUser()?.id ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1CA7A6),
        centerTitle: true,
        elevation: 0,
        title: const Text(
          'สิทธิพิเศษของฉัน',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1CA7A6)),
            )
          : _redemptions.isEmpty
              ? const Center(
                  child: Text(
                    'ยังไม่มีสิทธิพิเศษ',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: _redemptions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final redemption = _redemptions[index];
                    final title = redemption['reward_title']?.toString() ?? 'สิทธิพิเศษ';
                    final status = redemption['status']?.toString() ?? 'active';
                    final expiresAtRaw = redemption['expires_at']?.toString();
                    DateTime? expiresAt;
                    if (expiresAtRaw != null && expiresAtRaw.isNotEmpty) {
                      try {
                        expiresAt = DateTime.parse(expiresAtRaw).toLocal();
                      } catch (_) {
                        expiresAt = null;
                      }
                    }
                    final rawCreatedAt = redemption['created_at']?.toString() ?? '';
                    DateTime? createdAt;
                    try {
                      createdAt = DateTime.parse(rawCreatedAt).toLocal();
                    } catch (_) {
                      createdAt = null;
                    }

                    final code = (createdAt != null && userId.isNotEmpty)
                        ? RewardTicketPage.buildRewardCode(
                            userId: userId,
                            createdAt: createdAt,
                          )
                        : 'YIW-REWARD-UNKNOWN';

                    final statusInfo = _statusBadgeInfo(
                      status: status,
                      expiresAt: expiresAt,
                    );
                    final expiresLabel = expiresAt == null
                        ? 'ไม่พบวันหมดอายุ'
                        : 'หมดอายุ ${expiresAt.toString().split('.').first}';

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RewardTicketPage(
                              title: title,
                              redemption: redemption,
                              userId: userId,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.card_giftcard,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusInfo.backgroundColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      statusInfo.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: statusInfo.textColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    expiresLabel,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    code,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    createdAt == null
                                        ? 'ไม่พบวันสร้าง'
                                        : 'สร้างเมื่อ ${createdAt.toString().split('.').first}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: Colors.black26,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  _StatusBadgeInfo _statusBadgeInfo({
    required String status,
    required DateTime? expiresAt,
  }) {
    final now = DateTime.now();

    if (status == 'used') {
      return const _StatusBadgeInfo(
        label: 'ใช้แล้ว',
        textColor: Color(0xFFEF6C00),
        backgroundColor: Color(0xFFFFF3E0),
      );
    }

    if (status == 'expired' || (expiresAt != null && expiresAt.isBefore(now))) {
      return const _StatusBadgeInfo(
        label: 'หมดอายุ',
        textColor: Color(0xFFC62828),
        backgroundColor: Color(0xFFFFEBEE),
      );
    }

    return const _StatusBadgeInfo(
      label: 'ใช้งานได้',
      textColor: Color(0xFF2E7D32),
      backgroundColor: Color(0xFFE8F5E9),
    );
  }
}

class _StatusBadgeInfo {
  final String label;
  final Color textColor;
  final Color backgroundColor;

  const _StatusBadgeInfo({
    required this.label,
    required this.textColor,
    required this.backgroundColor,
  });
}
