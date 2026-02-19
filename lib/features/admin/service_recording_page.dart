import 'package:flutter/material.dart';
import '../../core/services/machine_service.dart';
import '../auth/auth_service.dart';
import '../../shared/widgets/app_toast.dart';

class ServiceRecordingPage extends StatefulWidget {
  final String userId;
  final String userName;
  final int userPoints;
  final String? branch;

  const ServiceRecordingPage({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPoints,
    this.branch,
  });

  @override
  State<ServiceRecordingPage> createState() => _ServiceRecordingPageState();
}

class _ServiceRecordingPageState extends State<ServiceRecordingPage> {
  String _selectedService = 'wash';
  int _selectedAmount = 50;
  int _selectedBaseAmount = 50;
  String _selectedWashTemp = 'cold';
  bool _isSaving = false;

  final Map<String, List<int>> _servicePrices = {
    'wash': [50, 60, 70],
    'dry': [40, 50, 60],
    'dry_clean': [80, 100, 120, 150],
  };

  int _calculatePoints(int amount) {
    // 1 บาท = 1 คะแนน
    return amount;
  }

  int _washTempOffset() {
    switch (_selectedWashTemp) {
      case 'warm':
        return 10;
      case 'hot':
        return 20;
      default:
        return 0;
    }
  }

  List<int> _currentAmounts() {
    if (_selectedService == 'wash') {
      return _servicePrices['wash']!
          .map((base) => base + _washTempOffset())
          .toList();
    }
    return _servicePrices[_selectedService]!;
  }

  Future<void> _saveService() async {
    setState(() => _isSaving = true);

    final adminId = AuthService.instance.currentUser()?.id;
    final points = _calculatePoints(_selectedAmount);

    final success = await MachineService.instance.createServiceRecord(
      userId: widget.userId,
      machineId: null,
      serviceType: _selectedService,
      branch: widget.branch ?? 'เชียงราย - เซ็นทรัลพลาซ่า',
      amountBaht: _selectedAmount,
      pointsEarned: points,
      paymentMethod: 'cash',
      adminId: adminId,
    );

    if (!mounted) return;

    setState(() => _isSaving = false);

    if (success) {
      AppToast.show(
        context,
        message: 'บันทึกสำเร็จ: +$points แต้ม',
        type: AppToastType.success,
      );
      Navigator.pop(context, true); // Return true = success
    } else {
      AppToast.show(
        context,
        message: 'บันทึกไม่สำเร็จ กรุณาลองใหม่',
        type: AppToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1CA7A6),
        title: const Text(
          'Record Service',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Customer',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.userName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.grade,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Points: ${widget.userPoints}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Service Type Selection
                  const Text(
                    'Select Service Type',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _serviceTypeButton(
                    icon: Icons.local_laundry_service,
                    label: 'Wash',
                    value: 'wash',
                    isSelected: _selectedService == 'wash',
                    onTap: () {
                      setState(() {
                        _selectedService = 'wash';
                        _selectedBaseAmount = _servicePrices['wash']![0];
                        _selectedAmount =
                            _selectedBaseAmount + _washTempOffset();
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  _serviceTypeButton(
                    icon: Icons.wind_power,
                    label: 'Dry',
                    value: 'dry',
                    isSelected: _selectedService == 'dry',
                    onTap: () {
                      setState(() {
                        _selectedService = 'dry';
                        _selectedAmount = _servicePrices['dry']![0];
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  _serviceTypeButton(
                    icon: Icons.dry_cleaning,
                    label: 'Dry Clean',
                    value: 'dry_clean',
                    isSelected: _selectedService == 'dry_clean',
                    onTap: () {
                      setState(() {
                        _selectedService = 'dry_clean';
                        _selectedAmount = _servicePrices['dry_clean']![0];
                      });
                    },
                  ),

                  const SizedBox(height: 28),

                  if (_selectedService == 'wash') ...[
                    const Text(
                      'เลือกอุณหภูมิน้ำ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _tempChip('น้ำเย็น', 'cold'),
                        _tempChip('น้ำอุ่น', 'warm'),
                        _tempChip('น้ำร้อน', 'hot'),
                      ],
                    ),
                    const SizedBox(height: 28),
                  ],

                  // Amount Selection
                  const Text(
                    'Select Amount (Baht)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _currentAmounts()
                        .map((amount) => _amountChip(amount))
                        .toList(),
                  ),

                  const SizedBox(height: 28),

                  // Points Preview
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.green.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Points to Earn',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '+${_calculatePoints(_selectedAmount)} pts',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.grade,
                            color: Colors.green,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Confirm Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _saveService,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1CA7A6),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Confirm & Record',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _serviceTypeButton({
    required IconData icon,
    required String label,
    required String value,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1CA7A6).withOpacity(0.15) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF1CA7A6) : Colors.grey.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF1CA7A6).withOpacity(0.15),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1CA7A6) : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? const Color(0xFF1CA7A6) : Colors.grey.shade600,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFF1CA7A6),
              ),
          ],
        ),
      ),
    );
  }

  Widget _amountChip(int amount) {
    final isSelected = _selectedAmount == amount;
    return GestureDetector(
      onTap: () {
        setState(() {
          if (_selectedService == 'wash') {
            _selectedBaseAmount = amount - _washTempOffset();
            _selectedAmount = amount;
          } else {
            _selectedAmount = amount;
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1CA7A6) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF1CA7A6) : Colors.grey.withOpacity(0.2),
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF1CA7A6).withOpacity(0.2),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: Text(
          '฿$amount',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _tempChip(String label, String value) {
    final isSelected = _selectedWashTemp == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedWashTemp = value;
          _selectedAmount = _selectedBaseAmount + _washTempOffset();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1CA7A6) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1CA7A6)
                : Colors.grey.withOpacity(0.2),
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF1CA7A6).withOpacity(0.2),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }
}
