import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:postgrest/src/types.dart';
import 'service_recording_page.dart';
import '../../core/supabase_client.dart';
import '../../shared/widgets/app_toast.dart';

class ScanQrPage extends StatefulWidget {
  final String? branch;

  const ScanQrPage({super.key, this.branch});

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> {
  late MobileScannerController cameraController;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  Future<void> _handleQrCode(String code) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    // DEBUG: Show what was scanned
    print('🔍 QR Code Scanned: $code');

    try {
      if (_isRewardCode(code)) {
        final handled = await _handleRewardCode(code);
        if (handled) return;
      }

      // Try searching by different fields: email, phone, or id
      // QR code might contain: user ID, email, phone, or membership number

      PostgrestMap? userData;

      // Check if code is a valid UUID format (not membership number format like YIW-YYYY-XXXXX)
      // UUID format: 8-4-4-4-12 hex characters
      final isUuidFormat = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$', 
        caseSensitive: false).hasMatch(code);

      // First try: Search by exact ID match (only if it's UUID format)
      if (isUuidFormat) {
        userData = await SupabaseManager.client
            .from('profiles')
            .select('id, first_name, last_name, points')
            .eq('id', code)
            .maybeSingle();

        print('🔍 Search by ID result: ${userData != null ? 'Found' : 'Not found'}');
      } else {
        print('⏭️  Skipping ID search - not UUID format');
      }

      // Second try: Search by email
      if (userData == null) {
        userData = await SupabaseManager.client
            .from('profiles')
            .select('id, first_name, last_name, points')
            .eq('email', code)
            .maybeSingle();
        print('🔍 Search by email result: ${userData != null ? 'Found' : 'Not found'}');
      }

      // Third try: Search by phone
      if (userData == null) {
        userData = await SupabaseManager.client
            .from('profiles')
            .select('id, first_name, last_name, points')
            .eq('phone', code)
            .maybeSingle();
        print('🔍 Search by phone result: ${userData != null ? 'Found' : 'Not found'}');
      }

      // Fourth try: Search by membership_number field
      if (userData == null && code.startsWith('YIW-')) {
        print('🔎 Searching by membership_number: $code');
        userData = await SupabaseManager.client
            .from('profiles')
            .select('id, first_name, last_name, points')
            .eq('membership_number', code)
            .maybeSingle();
        print('🔍 Search by membership_number result: ${userData != null ? 'Found' : 'Not found'}');
      }

      if (!mounted) return;

      if (userData != null) {
        print('✅ User found: ${userData['first_name']} ${userData['last_name']}');
        print('📋 User data: $userData');
        try {
          // ดึงข้อมูลและให้ type safe
          final userId = userData['id'].toString();
          final firstName = (userData['first_name'] ?? 'Unknown').toString();
          final lastName = (userData['last_name'] ?? '').toString();
          final points = (userData['points'] ?? 0);
          final userPoints = points is int ? points : int.tryParse(points.toString()) ?? 0;

          print('📋 Converted: id=$userId, name=$firstName $lastName, points=$userPoints');

          // ไปหน้า Service Recording
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceRecordingPage(
                userId: userId,
                userName: '$firstName $lastName'.trim(),
                userPoints: userPoints,
                branch: widget.branch,
              ),
            ),
          );

          // ถ้าบันทึกสำเร็จ กลับไปหน้าแรก
          if (result == true && mounted) {
            Navigator.pop(context);
          }
        } catch (navError) {
          print('❌ Navigation Error: $navError');
          if (mounted) {
            AppToast.show(
              context,
              message: 'ไม่สามารถเปิดหน้าบันทึกบริการได้',
              type: AppToastType.error,
            );
          }
        }
      } else {
        print('❌ User not found with scanned value: $code');
        if (mounted) {
          AppToast.show(
            context,
            message: 'ไม่พบผู้ใช้งาน: $code',
            type: AppToastType.warning,
          );
        }
      }
    } catch (e) {
      print('❌ Error: $e');
      if (mounted) {
        AppToast.show(
          context,
          message: 'เกิดข้อผิดพลาดระหว่างสแกน',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  bool _isRewardCode(String code) {
    // เช็ครูปแบบที่ง่ายขึ้น: ขึ้นต้น YIW- และไม่ใช่ membership
    return code.startsWith('YIW-') && code.length > 15;
  }

  Future<bool> _handleRewardCode(String code) async {
    final reward = await SupabaseManager.client
        .from('rewards_redemptions')
        .select('id, reward_title, status, expires_at, created_at')
        .eq('code', code)
        .maybeSingle();

    if (!mounted) return true;

    if (reward == null) {
      // ลองหาอีกรอบจาก fallback pattern
      print('⚠️  Reward code not found in DB: $code');
      return false;
    }

    final status = reward['status']?.toString() ?? 'active';
    final expiresAtRaw = reward['expires_at']?.toString();
    DateTime? expiresAt;
    if (expiresAtRaw != null && expiresAtRaw.isNotEmpty) {
      try {
        expiresAt = DateTime.parse(expiresAtRaw).toLocal();
      } catch (_) {
        expiresAt = null;
      }
    }

    if (status == 'used') {
      AppToast.show(
        context,
        message: 'สิทธิ์นี้ถูกใช้งานแล้ว',
        type: AppToastType.warning,
      );
      return true;
    }

    if (status == 'expired' || (expiresAt != null && expiresAt.isBefore(DateTime.now()))) {
      AppToast.show(
        context,
        message: 'สิทธิ์นี้หมดอายุแล้ว',
        type: AppToastType.warning,
      );
      return true;
    }

    final title = reward['reward_title']?.toString() ?? 'สิทธิพิเศษ';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการใช้โปรโมชัน'),
        content: Text('ใช้สิทธิ์: $title\nรหัส: $code'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'ยืนยัน',
              style: TextStyle(color: Color(0xFF1CA7A6)),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return true;
    }

    try {
      await SupabaseManager.client
          .from('rewards_redemptions')
          .update({'status': 'used'})
          .eq('id', reward['id']);

      if (!mounted) return true;

      AppToast.show(
        context,
        message: 'บันทึกการใช้โปรโมชันเรียบร้อย',
        type: AppToastType.success,
      );
      return true;
    } catch (e) {
      print('❌ Error updating reward status: $e');
      if (mounted) {
        AppToast.show(
          context,
          message: 'อัปเดตสถานะโปรโมชันไม่สำเร็จ',
          type: AppToastType.error,
        );
      }
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.black87,
        title: const Text(
          'Scan Membership QR',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Camera Preview
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  _handleQrCode(barcode.rawValue!);
                  break;
                }
              }
            },
          ),

          // QR Frame Overlay with gradient
          Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF1CA7A6),
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1CA7A6).withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Animated corner decorations
                  Positioned(
                    top: 0,
                    left: 0,
                    child: _corner(),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Transform.rotate(
                      angle: 1.5708,
                      child: _corner(),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: Transform.rotate(
                      angle: -1.5708,
                      child: _corner(),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Transform.rotate(
                      angle: 3.1416,
                      child: _corner(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Instructions with improved styling
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF1CA7A6).withOpacity(0.5),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1CA7A6).withOpacity(0.2),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.qr_code_2,
                        color: Color(0xFF1CA7A6),
                        size: 24,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Position QR code in frame',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Align your camera with the QR code',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Staff only: For service confirmation',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Processing Overlay
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.85),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFF1CA7A6),
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Scanning...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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

  Widget _corner() {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0xFF1CA7A6), width: 3),
          left: BorderSide(color: Color(0xFF1CA7A6), width: 3),
        ),
      ),
    );
  }
}
