import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/supabase_client.dart';

class RewardTicketArgs {
  final String title;
  final Map<String, dynamic>? redemption;
  final String userId;

  const RewardTicketArgs({
    required this.title,
    required this.redemption,
    required this.userId,
  });
}

class RewardTicketPage extends StatefulWidget {
  static const String routeName = '/reward-ticket';

  final String title;
  final Map<String, dynamic>? redemption;
  final String userId;

  const RewardTicketPage({
    super.key,
    required this.title,
    required this.redemption,
    required this.userId,
  });

  static String buildRewardCode({
    required String userId,
    required DateTime createdAt,
  }) {
    final date = createdAt.toUtc();
    final datePart =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    final timePart =
        '${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}${date.second.toString().padLeft(2, '0')}';
    final sanitized = userId.replaceAll('-', '').toUpperCase();
    final idPart = sanitized.length >= 6 ? sanitized.substring(0, 6) : sanitized;
    return 'YIW-$datePart-$timePart-$idPart';
  }

  @override
  State<RewardTicketPage> createState() => _RewardTicketPageState();
}

class _RewardTicketPageState extends State<RewardTicketPage> {
  Stream<List<Map<String, dynamic>>>? _redemptionStream;

  @override
  void initState() {
    super.initState();
    final redemptionId = widget.redemption?['id'];
    if (redemptionId != null) {
      _redemptionStream = SupabaseManager.client
          .from('rewards_redemptions')
          .stream(primaryKey: ['id'])
          .eq('id', redemptionId);
    }
  }

  @override
  Widget build(BuildContext context) {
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
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _redemptionStream,
        builder: (context, snapshot) {
          final rows = snapshot.data ?? const [];
          final redemption = rows.isNotEmpty ? rows.first : widget.redemption;

          final rawCreatedAt = redemption?['created_at']?.toString() ?? '';
          DateTime? createdAt;
          try {
            createdAt = DateTime.parse(rawCreatedAt).toLocal();
          } catch (_) {
            createdAt = null;
          }

          final rawExpiresAt = redemption?['expires_at']?.toString() ?? '';
          DateTime? expiresAt;
          try {
            expiresAt = DateTime.parse(rawExpiresAt).toLocal();
          } catch (_) {
            expiresAt = null;
          }

          final statusValue = redemption?['status']?.toString() ?? 'active';
          final isExpired = statusValue == 'expired' ||
              (expiresAt != null && expiresAt.isBefore(DateTime.now()));
          final isUsed = statusValue == 'used';

          String statusLabel = 'ใช้งานได้';
          Color statusTextColor = const Color(0xFF2E7D32);
          Color statusBgColor = const Color(0xFFE8F5E9);

          if (isUsed) {
            statusLabel = 'ใช้แล้ว';
            statusTextColor = const Color(0xFFEF6C00);
            statusBgColor = const Color(0xFFFFF3E0);
          } else if (isExpired) {
            statusLabel = 'หมดอายุ';
            statusTextColor = const Color(0xFFC62828);
            statusBgColor = const Color(0xFFFFEBEE);
          }

          final code = redemption?['code']?.toString();
          final fallbackCode = (createdAt != null && widget.userId.isNotEmpty)
              ? RewardTicketPage.buildRewardCode(
                  userId: widget.userId,
                  createdAt: createdAt,
                )
              : 'YIW-REWARD-UNKNOWN';
          final displayCode = (code != null && code.isNotEmpty)
              ? code
              : fallbackCode;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ตั๋วโปรโมชัน',
                        style:
                            TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.title.isEmpty ? 'สิทธิพิเศษ' : widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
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
                          data: displayCode,
                          version: QrVersions.auto,
                          size: 180,
                          backgroundColor: Colors.white,
                          errorCorrectionLevel: QrErrorCorrectLevel.H,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        displayCode,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        createdAt == null
                            ? 'ไม่พบวันสร้างสิทธิ์'
                            : 'สร้างเมื่อ ${createdAt.toString().split('.').first}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                      if (expiresAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'หมดอายุ ${expiresAt.toString().split('.').first}',
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'สถานะ: $statusLabel',
                          style: TextStyle(
                            color: statusTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                        'วิธีใช้งาน',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 8),
                      Text('• แสดง QR หรือตัวอักษรนี้ต่อพนักงาน'),
                      Text('• พนักงานจะบันทึกการใช้สิทธิ์ให้คุณ'),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
