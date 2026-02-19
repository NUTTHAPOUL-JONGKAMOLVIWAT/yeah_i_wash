import 'dart:async';
import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import '../../core/services/machine_service.dart';
import '../../shared/widgets/app_toast.dart';
import '../../core/supabase_client.dart';
import 'my_rewards_page.dart';
import 'reward_ticket_page.dart';

class PromotionPage extends StatefulWidget {
  const PromotionPage({super.key});

  @override
  State<PromotionPage> createState() => _PromotionPageState();
}

class _PromotionPageState extends State<PromotionPage> {
  static const int _promoRequiredWashes = 5;
  static const String _promoTitle = 'ซัก 5 ครั้ง แถม 1 ครั้ง';

  int _points = 0;
  bool _isLoading = true;
  bool _isRedeeming = false;
  bool _isUsingPromo = false;
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _redemptionsSubscription;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _redemptions = [];
  int _promoWashCount = 0;
  bool _promoEligible = false;

  @override
  void initState() {
    super.initState();
    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) {
      _isLoading = false;
      return;
    }

    _historySubscription = SupabaseManager.client
        .from('service_history')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .listen((rows) {
      _history = rows.map((row) => Map<String, dynamic>.from(row)).toList();
      _recalculatePoints();
      _recalculatePromoEligibility();
    });

    _redemptionsSubscription = SupabaseManager.client
        .from('rewards_redemptions')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .listen((rows) {
      _redemptions = rows.map((row) => Map<String, dynamic>.from(row)).toList();
      _recalculatePoints();
      _recalculatePromoEligibility();
    });

    _loadPoints();
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _redemptionsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadPoints() async {
    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) return;

    final history = await MachineService.instance
        .getUserServiceHistory(userId: userId, limit: 200);
    final redemptions = await MachineService.instance
        .getUserRedemptions(userId: userId, limit: 200);

    _history = history;
    _redemptions = redemptions;
    final points = _calculatePoints(history: history, redemptions: redemptions);

    _recalculatePromoEligibility();

    if (mounted) {
      setState(() {
        _points = points;
        _isLoading = false;
      });
    }
  }

  void _recalculatePoints() {
    final nextPoints = _calculatePoints(
      history: _history,
      redemptions: _redemptions,
    );

    if (mounted) {
      setState(() {
        _points = nextPoints;
        _isLoading = false;
      });
    }
  }

  void _recalculatePromoEligibility() {
    final lastRedeemAt = _redemptions
        .where((row) => row['reward_title'] == _promoTitle)
        .map<DateTime?>((row) {
      final raw = row['created_at']?.toString();
      if (raw == null || raw.isEmpty) return null;
      try {
        return DateTime.parse(raw).toLocal();
      } catch (_) {
        return null;
      }
    }).fold<DateTime?>(null, (latest, current) {
      if (current == null) return latest;
      if (latest == null) return current;
      return current.isAfter(latest) ? current : latest;
    });

    final washCount = _history.where((row) {
      if (row['service_type']?.toString() != 'wash') return false;
      if (lastRedeemAt == null) return true;

      final raw = row['created_at']?.toString();
      if (raw == null || raw.isEmpty) return false;
      try {
        final createdAt = DateTime.parse(raw).toLocal();
        return createdAt.isAfter(lastRedeemAt);
      } catch (_) {
        return false;
      }
    }).length;

    if (mounted) {
      setState(() {
        _promoWashCount = washCount;
        _promoEligible = washCount >= _promoRequiredWashes;
      });
    }
  }

  Future<void> _usePromotion() async {
    if (_isUsingPromo) return;

    if (!_promoEligible) {
      AppToast.show(
        context,
        message: 'สะสมซัก $_promoWashCount/$_promoRequiredWashes ครั้ง',
        type: AppToastType.warning,
      );
      return;
    }

    setState(() => _isUsingPromo = true);

    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) {
      setState(() => _isUsingPromo = false);
      return;
    }

    final redemption = await MachineService.instance.recordPromotionUsage(
      userId: userId,
      title: _promoTitle,
    );

    if (!mounted) return;

    setState(() => _isUsingPromo = false);

    if (redemption != null) {
      AppToast.show(
        context,
        message: 'ใช้โปรโมชันสำเร็จ: $_promoTitle',
        type: AppToastType.success,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RewardTicketPage(
            title: _promoTitle,
            redemption: redemption,
            userId: userId,
          ),
        ),
      );
      return;
    }

    AppToast.show(
      context,
      message: 'ใช้โปรโมชันไม่สำเร็จ กรุณาลองใหม่',
      type: AppToastType.error,
    );
  }

  int _calculatePoints({
    required List<Map<String, dynamic>> history,
    required List<Map<String, dynamic>> redemptions,
  }) {
    final earned = history.fold<int>(0, (total, row) {
      final value = row['points_earned'] ?? 0;
      if (value is int) return total + value;
      return total + (int.tryParse(value.toString()) ?? 0);
    });

    final spent = redemptions.fold<int>(0, (total, row) {
      final value = row['points_spent'] ?? 0;
      if (value is int) return total + value;
      return total + (int.tryParse(value.toString()) ?? 0);
    });

    final remaining = earned - spent;
    return remaining < 0 ? 0 : remaining;
  }

  Future<void> _redeemReward(String title, int cost) async {
    if (_points < cost) {
      AppToast.show(
        context,
        message: 'แต้มไม่เพียงพอ',
        type: AppToastType.warning,
      );
      return;
    }

    setState(() => _isRedeeming = true);

    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) {
      setState(() => _isRedeeming = false);
      return;
    }

    final success = await MachineService.instance.redeemPoints(
      userId: userId,
      points: cost,
      title: title,
    );

    if (!mounted) return;

    setState(() => _isRedeeming = false);

    if (success) {
      await _loadPoints();
      AppToast.show(
        context,
        message: 'แลกสำเร็จ: $title',
        type: AppToastType.success,
      );
      return;
    }

    AppToast.show(
      context,
      message: 'แลกไม่สำเร็จ กรุณาลองใหม่',
      type: AppToastType.error,
    );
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
          "โปรโมชัน & สิทธิพิเศษ",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      body: _isLoading || _isRedeeming || _isUsingPromo
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1CA7A6)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

            /// 🔵 คะแนนสะสมของคุณ
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF1CA7A6),
                          Color(0xFF18C3B6),
                        ],
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "คะแนนสะสมของคุณ",
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "$_points แต้ม",
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const Icon(
                          Icons.star_border,
                          color: Colors.white,
                          size: 40,
                        ),
                      ],
                    ),
                  ),

              const SizedBox(height: 24),

                  const Text(
                    "โปรโมชันแนะนำ",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

              const SizedBox(height: 16),

            /// 🔥 Highlight Promo Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFFA000),
                          Color(0xFFE91E63),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "พิเศษ",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    _promoTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    "สะสมซัก 5 ครั้งรับฟรี 1 ครั้งทันที!",
                    style: TextStyle(color: Colors.white70),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    "ใช้ได้ถึง 30 มี.ค. 2026",
                    style: TextStyle(color: Colors.white70),
                  ),

                  const SizedBox(height: 16),

                        GestureDetector(
                          onTap: _usePromotion,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _promoEligible
                                  ? "ใช้โปรโมชัน"
                                  : "สะสมซัก $_promoWashCount/$_promoRequiredWashes",
                              style: const TextStyle(
                                color: Colors.deepOrange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

              const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "แลกด้วยแต้ม",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MyRewardsPage(),
                            ),
                          );
                        },
                        child: const Text(
                          "ดูทั้งหมด",
                          style: TextStyle(color: Color(0xFF1CA7A6)),
                        ),
                      ),
                    ],
                  ),

              const SizedBox(height: 16),

            /// 🎁 Reward Cards
                  Row(
                    children: [
                      Expanded(
                        child: _RewardCard(
                          points: 500,
                          title: "ซักฟรี 1 ครั้ง",
                          subtitle: "แลกแต้มรับซักฟรี 1 รอบ",
                          enabled: _points >= 500,
                          onTap: () => _redeemReward(
                            'ซักฟรี 1 ครั้ง',
                            500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _RewardCard(
                          points: 300,
                          title: "ส่วนลด 50 บาท",
                          subtitle: "ใช้ได้กับบริการทุกประเภท",
                          enabled: _points >= 300,
                          onTap: () => _redeemReward(
                            'ส่วนลด 50 บาท',
                            300,
                          ),
                        ),
                      ),
                    ],
                  ),

              const SizedBox(height: 16),

                  _RewardCard(
                    points: 200,
                    title: "ผงซักฟอกฟรี",
                    subtitle: "แลกรับผงซักฟอกฟรี 1 แพ็ค",
                    enabled: _points >= 200,
                    onTap: () => _redeemReward(
                      'ผงซักฟอกฟรี',
                      200,
                    ),
                  ),

              const SizedBox(height: 24),

              const Text(
                "เงื่อนไขการใช้งาน",
                style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("• โปรโมชันใช้ได้ตามระยะเวลาที่กำหนด"),
                        Text("• แต้มสะสมมีอายุ 1 ปี"),
                        Text("• ไม่สามารถแลกเปลี่ยนเป็นเงินสดได้"),
                        Text("• บริษัทสงวนสิทธิ์ในการเปลี่ยนแปลง"),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  final int points;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _RewardCard({
    required this.points,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final buttonColor = enabled ? const Color(0xFF1CA7A6) : Colors.grey;
    final badgeColor = enabled ? const Color(0xFFDFF3F5) : Colors.grey.shade200;
    final badgeText = enabled ? const Color(0xFF1CA7A6) : Colors.grey;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: enabled ? const Color(0xFF1CA7A6) : Colors.grey.shade200,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.card_giftcard,
              size: 40,
              color: enabled ? const Color(0xFF1CA7A6) : Colors.grey,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$points แต้ม',
                style: TextStyle(
                  color: badgeText,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: buttonColor,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                enabled ? 'แลกเลย' : 'แต้มไม่พอ',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
