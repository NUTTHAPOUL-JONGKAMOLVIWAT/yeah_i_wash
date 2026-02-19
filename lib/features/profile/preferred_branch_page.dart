import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import '../../shared/widgets/app_toast.dart';

class PreferredBranchPage extends StatefulWidget {
  static const String routeName = '/preferred-branch';

  const PreferredBranchPage({super.key});

  @override
  State<PreferredBranchPage> createState() => _PreferredBranchPageState();
}

class _PreferredBranchPageState extends State<PreferredBranchPage> {
  static const Color _primaryColor = Color(0xFF1CA7A6);

  bool _initialized = false;
  bool _isSaving = false;
  String? _selectedBranch;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _branches = const [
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

  List<String> get _filteredBranches {
    final keyword = _searchController.text.trim().toLowerCase();
    if (keyword.isEmpty) return _branches;

    return _branches
        .where((branch) => branch.toLowerCase().contains(keyword))
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.isNotEmpty) {
      _selectedBranch = args;
    }

    _initialized = true;
  }

  Future<void> _saveBranch() async {
    if (_selectedBranch == null || _selectedBranch!.isEmpty || _isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await AuthService.instance.updatePreferredBranch(_selectedBranch!);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (err) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'บันทึกสาขาไม่สำเร็จ: ${err.toString()}',
        type: AppToastType.error,
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),
      appBar: AppBar(
        title: const Text('เปลี่ยนสาขาประจำ'),
        backgroundColor: _primaryColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: const BoxDecoration(
              color: _primaryColor,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            child: Row(
              children: const [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.location_city, color: _primaryColor),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'เลือกสาขาที่คุณใช้งานบ่อย',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'สาขาในจังหวัดเชียงราย 20 ร้าน',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'ค้นหาสาขา',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: _primaryColor,
                    width: 1.4,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          Expanded(
            child: _filteredBranches.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off, color: Colors.black45, size: 34),
                        SizedBox(height: 8),
                        Text(
                          'ไม่พบสาขาที่ค้นหา',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _filteredBranches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final branch = _filteredBranches[index];
                      final selected = _selectedBranch == branch;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: selected
                              ? _primaryColor.withOpacity(0.08)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? _primaryColor
                                : Colors.grey.shade300,
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() {
                              _selectedBranch = branch;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                backgroundColor: Color(0x141CA7A6),
                                child: Icon(
                                  Icons.local_laundry_service,
                                  color: _primaryColor,
                                ),
                              ),
                              title: Text(
                                branch,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: const Text(
                                'จังหวัดเชียงราย',
                                style: TextStyle(fontSize: 12),
                              ),
                              trailing: selected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: _primaryColor,
                                    )
                                  : const Icon(
                                      Icons.radio_button_unchecked,
                                      color: Colors.black38,
                                    ),
                              selected: selected,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: (_selectedBranch == null || _isSaving)
                    ? null
                    : _saveBranch,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save, color: Colors.white),
                label: Text(
                  _isSaving ? 'กำลังบันทึก...' : 'บันทึกสาขาประจำ',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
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
