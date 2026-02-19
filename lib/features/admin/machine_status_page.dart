import 'package:flutter/material.dart';
import '../../core/services/machine_service.dart';
import '../../shared/widgets/app_toast.dart';

enum MachineStatus { available, inUse, maintenance }

class MachineStatusPage extends StatefulWidget {
  final String? branch;

  const MachineStatusPage({super.key, this.branch});

  @override
  State<MachineStatusPage> createState() => _MachineStatusPageState();
}

class _MachineStatusPageState extends State<MachineStatusPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _washers = [];
  List<Map<String, dynamic>> _dryers = [];

  @override
  void initState() {
    super.initState();
    _loadMachines();
  }

  Future<void> _loadMachines() async {
    final washers = await MachineService.instance
        .getMachinesByType('washer', branch: widget.branch);
    final dryers = await MachineService.instance
        .getMachinesByType('dryer', branch: widget.branch);

    if (mounted) {
      setState(() {
        _washers = washers;
        _dryers = dryers;
        _isLoading = false;
      });
    }
  }

  void _showStatusSelector(Map<String, dynamic> machine) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "${machine['machine_type'] == 'washer' ? '🧺 Washer' : '🌀 Dryer'} #${machine['machine_number']}",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Change machine status",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              _statusOption(
                icon: Icons.check_circle,
                label: "Available",
                color: Colors.green,
                onTap: () async {
                  Navigator.pop(context);
                  await _updateStatus(machine['id'], 'available');
                },
              ),
              const SizedBox(height: 10),
              _statusOption(
                icon: Icons.schedule,
                label: "In Use",
                color: Colors.blue,
                onTap: () async {
                  Navigator.pop(context);
                  await _updateStatus(machine['id'], 'in_use');
                },
              ),
              const SizedBox(height: 10),
              _statusOption(
                icon: Icons.warning,
                label: "Maintenance",
                color: Colors.red,
                onTap: () async {
                  Navigator.pop(context);
                  await _updateStatus(machine['id'], 'maintenance');
                },
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateStatus(int machineId, String newStatus) async {
    final success = await MachineService.instance.updateMachineStatus(
      machineId,
      newStatus,
    );

    if (mounted) {
      if (success) {
        AppToast.show(
          context,
          message: 'อัปเดตสถานะสำเร็จ',
          type: AppToastType.success,
        );
        _loadMachines(); // Reload data
      } else {
        AppToast.show(
          context,
          message: 'อัปเดตสถานะไม่สำเร็จ',
          type: AppToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1CA7A6),
        title: const Text(
          "Machine Status",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadMachines,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ===== WASHERS SECTION =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1CA7A6).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.local_laundry_service,
                        color: Color(0xFF1CA7A6),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Washers",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1CA7A6).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${_washers.length}",
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1CA7A6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _machineGrid(_washers),

            const SizedBox(height: 40),

            /// ===== DRYERS SECTION =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF7043).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.wind_power,
                        color: Color(0xFFFF7043),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Dryers",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF7043).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${_dryers.length}",
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFF7043),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _machineGrid(_dryers),
          ],
        ),
      ),
    );
  }

  Widget _machineGrid(List<Map<String, dynamic>> machines) {
    if (machines.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('No machines found'),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: machines.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemBuilder: (context, index) {
        final machine = machines[index];
        return _machineCard(
          machine: machine,
          onTap: () => _showStatusSelector(machine),
        );
      },
    );
  }

  Widget _machineCard({
    required Map<String, dynamic> machine,
    required VoidCallback onTap,
  }) {
    final status = machine['status'] ?? 'available';
    final number = machine['machine_number'] ?? 0;

    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (status) {
      case 'available':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusLabel = 'Available';
        break;
      case 'in_use':
        statusColor = Colors.blue;
        statusIcon = Icons.schedule;
        statusLabel = 'In Use';
        break;
      case 'maintenance':
        statusColor = Colors.red;
        statusIcon = Icons.warning;
        statusLabel = 'Maintenance';
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
        statusLabel = status;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: statusColor.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                machine['machine_type'] == 'washer'
                    ? Icons.local_laundry_service
                    : Icons.wind_power,
                size: 32,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Machine #$number",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: statusColor),
                  const SizedBox(width: 4),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_ios, size: 14, color: color.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }

}
