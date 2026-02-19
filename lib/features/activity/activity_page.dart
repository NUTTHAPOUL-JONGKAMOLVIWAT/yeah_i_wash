import 'dart:async';
import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import '../../core/services/machine_service.dart';
import '../../core/supabase_client.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  int _selectedTab = 0; // 0 = history, 1 = points
  bool _isLoading = true;
  int _totalServices = 0;
  int _totalPoints = 0;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _points = [];
  List<Map<String, dynamic>> _redemptions = [];
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _redemptionsSubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    final userId = AuthService.instance.currentUser()?.id;
    if (userId != null) {
      _historySubscription = SupabaseManager.client
          .from('service_history')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .listen((rows) {
        final history = rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        if (mounted) {
          setState(() {
            _history = history;
            _totalServices = history.length;
            _points = _buildPointsHistory(
              history: _history,
              redemptions: _redemptions,
            );
            _totalPoints = _calculateTotalPoints(
              history: _history,
              redemptions: _redemptions,
            );
            _isLoading = false;
          });
        }
      });

      _redemptionsSubscription = SupabaseManager.client
          .from('rewards_redemptions')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .listen((rows) {
        final redemptions = rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        if (mounted) {
          setState(() {
            _redemptions = redemptions;
            _points = _buildPointsHistory(
              history: _history,
              redemptions: redemptions,
            );
            _totalPoints = _calculateTotalPoints(
              history: _history,
              redemptions: _redemptions,
            );
            _isLoading = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _redemptionsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    final userId = AuthService.instance.currentUser()?.id;
    if (userId == null) return;

    final profile = await AuthService.instance.getMyProfile();
    final rawPoints = profile?['points'] ?? 0;
    final points = rawPoints is int
        ? rawPoints
        : int.tryParse(rawPoints.toString()) ?? 0;

    final history = await MachineService.instance
        .getUserServiceHistory(userId: userId, limit: 100);

    final redemptions = await MachineService.instance
        .getUserRedemptions(userId: userId, limit: 100);

    final pointsHistory = _buildPointsHistory(
      history: history,
      redemptions: redemptions,
    );

    if (mounted) {
      setState(() {
        _totalServices = history.length;
        _totalPoints = points;
        _history = history;
        _points = pointsHistory;
        _redemptions = redemptions;
        _totalPoints = _calculateTotalPoints(
          history: history,
          redemptions: redemptions,
        );
        _isLoading = false;
      });
    }
  }

  int _calculateTotalPoints({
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

  List<Map<String, dynamic>> _buildPointsHistory({
    required List<Map<String, dynamic>> history,
    required Iterable<dynamic> redemptions,
  }) {
    final redemptionItems = redemptions
        .map((row) => {
              'created_at': row['created_at'],
              'points': (row['points_spent'] ?? row['points'] ?? 0),
              'title': row['reward_title'] ?? 'แลกสิทธิพิเศษ',
              'kind': 'redeem',
            })
        .toList();

    final pointsHistory = history
        .where((row) => (row['points_earned'] ?? 0) != 0)
        .map((row) => {
              'created_at': row['created_at'],
              'points': (row['points_earned'] ?? 0),
              'title': 'รับคะแนนจากการใช้บริการ',
              'kind': 'earn',
            })
        .toList();

    pointsHistory.addAll(redemptionItems);
    pointsHistory.sort((a, b) {
      final aTime = (a['created_at'] ?? '').toString();
      final bTime = (b['created_at'] ?? '').toString();
      return bTime.compareTo(aTime);
    });

    return pointsHistory;
  }

  String _serviceLabel(String? type) {
    switch (type) {
      case 'wash':
        return 'ซักผ้า';
      case 'dry':
        return 'อบผ้า';
      case 'dry_clean':
        return 'ซักแห้ง';
      default:
        return type ?? 'ใช้บริการ';
    }
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final date = DateTime.parse(raw).toLocal();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$day/$month/$year · $hour:$minute';
    } catch (_) {
      return raw;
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
          "กิจกรรมของฉัน",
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

                  /// 🔵 Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          title: "ใช้บริการทั้งหมด",
                          value: "$_totalServices ครั้ง",
                          gradient: const [
                            Color(0xFF1CA7A6),
                            Color(0xFF18C3B6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _SummaryCard(
                          title: "คะแนนสะสม",
                          value: "$_totalPoints แต้ม",
                          gradient: const [
                            Color(0xFFFF8A65),
                            Color(0xFFF06292),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

            /// 🔘 Toggle Bar
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedTab = 0;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedTab == 0
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          "ประวัติการใช้",
                          style: TextStyle(
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedTab = 1;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedTab == 1
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: const Text("คะแนน"),
                      ),
                    ),
                  ),
                ],
              ),
            ),

              const SizedBox(height: 24),

            /// 🔥 เปลี่ยนเนื้อหาตามแท็บ
                  _selectedTab == 0
                      ? _HistorySection(
                          items: _history,
                          formatDateTime: _formatDateTime,
                          serviceLabel: _serviceLabel,
                        )
                      : _PointSection(
                          items: _points,
                          formatDateTime: _formatDateTime,
                        ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}

/// ================= HISTORY =================

class _HistorySection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final String Function(String?) formatDateTime;
  final String Function(String?) serviceLabel;

  const _HistorySection({
    required this.items,
    required this.formatDateTime,
    required this.serviceLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีประวัติการใช้บริการ',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    return Column(
      children: [
        for (final item in items) ...[
          _HistoryCard(
            title: serviceLabel(item['service_type']?.toString()),
            date: formatDateTime(item['created_at']?.toString()),
            amount: item['amount_baht'],
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final String title;
  final String date;
  final dynamic amount;

  const _HistoryCard({
    required this.title,
    required this.date,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_laundry_service,
              color: Colors.black54),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const Spacer(),
          Text(
            amount == null ? '' : '฿${amount.toString()}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

/// ================= POINTS =================

class _PointSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final String Function(String?) formatDateTime;

  const _PointSection({
    required this.items,
    required this.formatDateTime,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีรายการคะแนน',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    return Column(
      children: [
        for (final item in items) ...[
          _PointCard(
            title: item['title']?.toString() ?? 'รายการคะแนน',
            point: item['kind'] == 'redeem'
                ? '-${item['points'] ?? 0}'
                : '+${item['points'] ?? 0}',
            date: formatDateTime(item['created_at']?.toString()),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _PointCard extends StatelessWidget {
  final String title;
  final String point;
  final String date;

  const _PointCard({
    required this.title,
    required this.point,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    final isMinus = point.startsWith('-');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(date,
                  style: const TextStyle(
                      color: Colors.black54)),
            ],
          ),
          Text(
            point,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isMinus
                  ? Colors.red
                  : Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}

/// ================= SUMMARY =================

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final List<Color> gradient;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: gradient),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
