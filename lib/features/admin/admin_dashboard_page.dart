import 'package:flutter/material.dart';
import 'machine_status_page.dart';
import 'scan_qr_page.dart';
import 'daily_summary_page.dart';
import 'branch_selector_page.dart';
import '../auth/auth_service.dart';
import '../auth/welcome_page.dart';
import '../../core/services/machine_service.dart';
import '../../shared/widgets/app_toast.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool _isChecking = true;
  bool _isLoadingMachines = true;
  Map<String, dynamic>? _machinesSummary;
  String? _selectedBranch;

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    final isAdmin = await AuthService.instance.isAdmin();

    if (!mounted) return;

    if (!isAdmin) {
      Navigator.pop(context);
      AppToast.show(
        context,
        message: 'คุณไม่มีสิทธิ์เข้าถึงหน้านี้',
        type: AppToastType.error,
      );
      return;
    }

    setState(() {
      _isChecking = false;
    });

    // เลือกสาขาก่อน
    _selectBranch();
  }

  Future<void> _selectBranch() async {
    final branch = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BranchSelectorPage()),
    );

    if (branch != null && mounted) {
      setState(() {
        _selectedBranch = branch;
      });
      _loadMachinesSummary();
    }
  }

  Future<void> _loadMachinesSummary() async {
    final summary = await MachineService.instance
        .getMachinesSummary(branch: _selectedBranch);
    if (mounted) {
      setState(() {
        _machinesSummary = summary;
        _isLoadingMachines = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1CA7A6),
        title: const Text(
          "Admin Dashboard",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: GestureDetector(
                onTap: _selectBranch,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        _selectedBranch ?? 'Select',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ===== WELCOME HEADER =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1CA7A6), Color(0xFF0F7F7E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1CA7A6).withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome Back! 👋',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Manage your laundry shop efficiently',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            /// ===== MACHINE STATUS SECTION =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Machine Status",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                if (!_isLoadingMachines)
                  GestureDetector(
                    onTap: _loadMachinesSummary,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.refresh,
                        size: 20,
                        color: Color(0xFF1CA7A6),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            _isLoadingMachines
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      Expanded(
                        child: _statusCard(
                          title: "Washers",
                          available: _machinesSummary?['washers']['available'] ?? 0,
                          total: _machinesSummary?['washers']['total'] ?? 0,
                          icon: Icons.local_laundry_service,
                          color: const Color(0xFF1CA7A6),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _statusCard(
                          title: "Dryers",
                          available: _machinesSummary?['dryers']['available'] ?? 0,
                          total: _machinesSummary?['dryers']['total'] ?? 0,
                          icon: Icons.wind_power,
                          color: const Color(0xFFFF7043),
                        ),
                      ),
                    ],
                  ),

            const SizedBox(height: 40),

            /// ===== QUICK ACTIONS SECTION =====
            const Text(
              "Quick Actions",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 16),

            _actionCard(
              context,
              icon: Icons.settings_remote,
              title: "Update Machine Status",
              subtitle: "Change machine availability",
              color: const Color(0xFF1CA7A6),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MachineStatusPage(branch: _selectedBranch),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _actionCard(
              context,
              icon: Icons.qr_code,
              title: "Scan Membership QR",
              subtitle: "Record customer service",
              color: const Color(0xFFFF7043),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScanQrPage(branch: _selectedBranch),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _actionCard(
              context,
              icon: Icons.assessment,
              title: "Daily Summary",
              subtitle: "View today's statistics",
              color: const Color(0xFF4CAF50),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DailySummaryPage(branch: _selectedBranch),
                  ),
                );
              },
            ),

            const SizedBox(height: 40),

            /// ===== LOGOUT BUTTON =====
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, size: 20),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await AuthService.instance.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        WelcomePage.routeName,
        (route) => false,
      );
    }
  }

  Widget _statusCard({
    required String title,
    required int available,
    required int total,
    required IconData icon,
    required Color color,
  }) {
    final percentage = total > 0 ? (available / total * 100).toInt() : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$available/$total',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: available / (total > 0 ? total : 1),
              minHeight: 6,
              backgroundColor: Colors.grey.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% Available',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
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
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: color.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
