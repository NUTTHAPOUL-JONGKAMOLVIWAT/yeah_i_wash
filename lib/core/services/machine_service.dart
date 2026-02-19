import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_client.dart';

class MachineService {
  MachineService._private();
  static final MachineService instance = MachineService._private();

  SupabaseClient get _client => SupabaseManager.client;

  /// ดึงสถานะเครื่องทั้งหมด (ตามสาขา)
  Future<Map<String, dynamic>> getMachinesSummary({String? branch}) async {
    try {
      var query = _client.from('machines').select('machine_type, status');
      
      if (branch != null && branch.isNotEmpty) {
        query = query.eq('branch', branch);
      }
      
      final data = await query as List<dynamic>;

      int availableWashers = 0;
      int totalWashers = 0;
      int availableDryers = 0;
      int totalDryers = 0;

      for (var machine in data) {
        final type = machine['machine_type'];
        final status = machine['status'];

        if (type == 'washer') {
          totalWashers++;
          if (status == 'available') availableWashers++;
        } else if (type == 'dryer') {
          totalDryers++;
          if (status == 'available') availableDryers++;
        }
      }

      return {
        'washers': {
          'available': availableWashers,
          'total': totalWashers,
        },
        'dryers': {
          'available': availableDryers,
          'total': totalDryers,
        },
      };
    } catch (e) {
      print('Error fetching machines summary: $e');
      return {
        'washers': {'available': 0, 'total': 0},
        'dryers': {'available': 0, 'total': 0},
      };
    }
  }

  /// ดึงรายการเครื่องตามประเภท (และสาขา)
  Future<List<Map<String, dynamic>>> getMachinesByType(
    String type, {
    String? branch,
  }) async {
    try {
      var query = _client.from('machines').select().eq('machine_type', type);
      
      if (branch != null && branch.isNotEmpty) {
        query = query.eq('branch', branch);
      }
      
      final data = await query.order('machine_number') as List<dynamic>;

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Error fetching machines by type: $e');
      return [];
    }
  }

  /// อัปเดตสถานะเครื่อง
  Future<bool> updateMachineStatus(int machineId, String status) async {
    try {
      await _client
          .from('machines')
          .update({'status': status})
          .eq('id', machineId);
      return true;
    } catch (e) {
      print('Error updating machine status: $e');
      return false;
    }
  }

  /// ดึงสรุปยอดประจำวัน
  Future<Map<String, dynamic>> getDailySummary({String? branch}) async {
    try {
      final nowUtc = DateTime.now().toUtc();
      final startOfDayUtc = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day);
      final endOfDayUtc = startOfDayUtc.add(const Duration(days: 1));

      var query = _client
          .from('service_history')
          .select('service_type, amount_baht, amount, created_at')
          .gte('created_at', startOfDayUtc.toIso8601String())
          .lt('created_at', endOfDayUtc.toIso8601String());

      if (branch != null && branch.isNotEmpty) {
        query = query.eq('branch', branch);
      }

      final data = await query as List<dynamic>;

      int totalWashes = 0;
      int totalDrys = 0;
      int totalRevenue = 0;

      for (var service in data) {
        final type = service['service_type'];
        final amountBaht = service['amount_baht'];
        if (amountBaht is int) {
          totalRevenue += amountBaht;
        } else if (amountBaht != null) {
          totalRevenue += int.tryParse(amountBaht.toString()) ?? 0;
        } else {
          final amount = service['amount'];
          if (amount is num) {
            totalRevenue += amount.round();
          } else if (amount != null) {
            totalRevenue += (double.tryParse(amount.toString()) ?? 0).round();
          }
        }

        if (type == 'wash') {
          totalWashes++;
        } else if (type == 'dry') {
          totalDrys++;
        }
      }

      return {
        'total_washes': totalWashes,
        'total_drys': totalDrys,
        'total_revenue': totalRevenue,
      };
    } catch (e) {
      print('Error fetching daily summary: $e');
      return {
        'total_washes': 0,
        'total_drys': 0,
        'total_revenue': 0,
      };
    }
  }

  /// สร้างบันทึกการใช้บริการ
  Future<bool> createServiceRecord({
    required String userId,
    required int? machineId,
    required String serviceType,
    required String branch,
    required int amountBaht,
    int pointsEarned = 0,
    String? paymentMethod,
    String? adminId,
    String? notes,
  }) async {
    try {
      await _client.from('service_history').insert({
        'user_id': userId,
        'machine_id': machineId,
        'service_type': serviceType,
        'branch': branch,
        'amount': amountBaht,
        'amount_baht': amountBaht,
        'points_earned': pointsEarned,
        'payment_method': paymentMethod,
        'admin_id': adminId,
        'notes': notes,
      });

      return true;
    } catch (e) {
      print('Error creating service record: $e');
      return false;
    }
  }

  /// สรุปค่าใช้จ่ายของเดือนปัจจุบันสำหรับผู้ใช้
  Future<Map<String, dynamic>> getMonthlySpending({
    required String userId,
    required DateTime month,
  }) async {
    try {
      final nowUtc = month.toUtc();
      final start = DateTime.utc(nowUtc.year, nowUtc.month, 1);
      final end = DateTime.utc(nowUtc.year, nowUtc.month + 1, 1);

        final rows = await _client
          .from('service_history')
          .select('amount_baht, amount')
          .eq('user_id', userId)
          .gte('created_at', start.toIso8601String())
          .lt('created_at', end.toIso8601String());

      final list = rows as List<dynamic>;
      int total = 0;
      for (final row in list) {
        final amountBaht = row['amount_baht'];
        if (amountBaht is int) {
          total += amountBaht;
          continue;
        }
        if (amountBaht != null) {
          total += int.tryParse(amountBaht.toString()) ?? 0;
          continue;
        }

        final amount = row['amount'];
        if (amount is num) {
          total += amount.round();
        } else if (amount != null) {
          total += (double.tryParse(amount.toString()) ?? 0).round();
        }
      }

      return {
        'total': total,
        'count': list.length,
      };
    } catch (e) {
      print('Error fetching monthly spending: $e');
      return {
        'total': 0,
        'count': 0,
      };
    }
  }

  /// ดึงประวัติการใช้บริการของผู้ใช้
  Future<List<Map<String, dynamic>>> getUserServiceHistory({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final rows = await _client
          .from('service_history')
          .select('service_type, created_at, points_earned, amount_baht')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      final list = rows as List<dynamic>;
      return List<Map<String, dynamic>>.from(list);
    } catch (e) {
      print('Error fetching user service history: $e');
      return [];
    }
  }

  /// ดึงประวัติการแลกแต้มของผู้ใช้
  Future<List<Map<String, dynamic>>> getUserRedemptions({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final rows = await _client
          .from('rewards_redemptions')
          .select('reward_title, points_spent, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      final list = rows as List<dynamic>;
      return List<Map<String, dynamic>>.from(list);
    } catch (e) {
      print('Error fetching redemptions: $e');
      return [];
    }
  }

  /// แลกแต้ม (บันทึกลง rewards_redemptions + หักแต้ม)
  Future<bool> redeemPoints({
    required String userId,
    required int points,
    required String title,
  }) async {
    try {
      await _client.rpc('redeem_user_points', params: {
        'p_user_id': userId,
        'p_points': points,
        'p_title': title,
      });
      return true;
    } catch (e) {
      print('Error redeeming points: $e');
      return false;
    }
  }

  /// บันทึกการใช้โปรโมชัน (ไม่หักแต้ม)
  Future<Map<String, dynamic>?> recordPromotionUsage({
    required String userId,
    required String title,
  }) async {
    try {
      final response = await _client.from('rewards_redemptions').insert({
        'user_id': userId,
        'reward_title': title,
        'points_spent': 0,
      }).select().maybeSingle();

      if (response == null) return null;
      return Map<String, dynamic>.from(response);
    } catch (e) {
      print('Error recording promotion usage: $e');
      return null;
    }
  }
}
