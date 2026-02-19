import 'package:flutter/material.dart';

class BranchSelectorPage extends StatefulWidget {
  const BranchSelectorPage({super.key});

  @override
  State<BranchSelectorPage> createState() => _BranchSelectorPageState();
}

class _BranchSelectorPageState extends State<BranchSelectorPage> {
  String? _selectedBranch;

  final List<String> _branches = [
    'เชียงราย - เซ็นทรัลพลาซ่า',
    'เชียงราย - บิ๊กซี',
    'เชียงราย - โลตัส',
    'เชียงราย - ศูนย์การค้าเมโทร',
    'เชียงราย - ถนนเจริญเมือง',
    'เชียงราย - แม่จัน',
    'เชียงราย - เชียงแสน',
    'เชียงราย - พาน',
    'เชียงราย - เวียงป่าเป้า',
    'เชียงราย - เทิง',
    'เชียงราย - แม่สาย',
    'เชียงราย - เชียงของ',
    'เชียงราย - ดอยหลวง',
    'เชียงราย - เวียงชัย',
    'เชียงราย - แม่ลาว',
    'เชียงราย - เวียงเชียงรุ้ง',
    'เชียงราย - เวียงแก่น',
    'เชียงราย - ป่าแดด',
    'เชียงราย - ขุนตาล',
    'เชียงราย - แม่สรวย',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1CA7A6),
        title: const Text(
          'Select Branch',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1CA7A6), Color(0xFF0F7F7E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.store,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Select Your Branch',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose which branch you\'ll manage',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Branch List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _branches.length,
              itemBuilder: (context, index) {
                final branch = _branches[index];
                final isSelected = _selectedBranch == branch;
                final isChiangRai = branch.startsWith('เชียงราย');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          _selectedBranch = branch;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1CA7A6).withOpacity(0.15)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF1CA7A6)
                                : Colors.grey.withOpacity(0.2),
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color:
                                        const Color(0xFF1CA7A6).withOpacity(0.2),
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
                                color: isChiangRai
                                    ? Colors.orange.withOpacity(0.2)
                                    : const Color(0xFF1CA7A6).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.location_on,
                                color: isChiangRai
                                    ? Colors.orange
                                    : const Color(0xFF1CA7A6),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    branch.split(' - ')[0],
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    branch.split(' - ')[1],
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? const Color(0xFF1CA7A6)
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1CA7A6),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Confirm Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _selectedBranch != null
                    ? () {
                        Navigator.pop(context, _selectedBranch);
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1CA7A6),
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Confirm Branch',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
