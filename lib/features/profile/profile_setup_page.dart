import 'package:flutter/material.dart';
import '../../shared/widgets/app_toast.dart';
import 'avatar_page.dart';

class ProfileSetupPage extends StatefulWidget {
  static const String routeName = '/profile-setup';

  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _middleName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _birthday = TextEditingController();

  String? _gender;

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final initialDate = DateTime(now.year - 18, now.month, now.day);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (pickedDate == null) return;

    final day = pickedDate.day.toString().padLeft(2, '0');
    final month = pickedDate.month.toString().padLeft(2, '0');
    final year = pickedDate.year.toString();

    setState(() {
      _birthday.text = '$day/$month/$year';
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _birthday.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _gender == null) {
      AppToast.show(
        context,
        message: 'กรุณากรอกข้อมูลให้ครบ',
        type: AppToastType.warning,
      );
      return;
    }

    final profileData = {
      "firstName": _firstName.text.trim(),
      "middleName": _middleName.text.trim(),
      "lastName": _lastName.text.trim(),
      "phone": _phone.text.trim(),
      "birthday": _birthday.text.trim(),
      "gender": _gender,
    };

    Navigator.pushNamed(context, AvatarPage.routeName, arguments: profileData);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB), // 🔥 สีเดียวกับ login

      body: SafeArea(
        child: Stack(
          children: [
            /// 🔙 Back (ตำแหน่งเหมือน Login/OTP)
            Positioned(
              top: 0,
              left: 12,
              child: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            /// 🔥 Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 60, bottom: 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "ให้เรารู้จักคุณเพิ่มขึ้นหน่อยอิอิ",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 32),

                      const Text(
                        "ชื่อของคุณ",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 16),

                      _buildInput(_firstName, "ชื่อ", required: true),
                      const SizedBox(height: 16),
                      _buildInput(_middleName, "ชื่อกลาง (ถ้ามี)"),
                      const SizedBox(height: 16),
                      _buildInput(_lastName, "นามสกุล", required: true),

                      const SizedBox(height: 16),

                      _buildInput(
                        _phone,
                        "เบอร์โทรศัพท์",
                        required: true,
                        keyboardType: TextInputType.phone,
                      ),

                      const SizedBox(height: 32),

                      const Text(
                        "วันเกิด",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 16),

                      _buildInput(
                        _birthday,
                        "เลือกวัน/เดือน/ปี",
                        readOnly: true,
                        onTap: _pickBirthday,
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        "กรุณากรอกปี ค.ศ.",
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),

                      const SizedBox(height: 32),

                      const Text(
                        "เพศ",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(child: _genderButton("ชาย", "male")),
                          const SizedBox(width: 12),
                          Expanded(child: _genderButton("หญิง", "female")),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _genderButton("อื่น ๆ", "other", fullWidth: true),
                    ],
                  ),
                ),
              ),
            ),

            /// 🔵 Floating Next Button
            Positioned(
              bottom: 32,
              right: 24,
              child: GestureDetector(
                onTap: _submit,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        _gender != null &&
                            _firstName.text.isNotEmpty &&
                            _lastName.text.isNotEmpty
                        ? const Color(0xFF1CA7A6)
                        : const Color(0xFFCED4DA),
                  ),
                  child: const Icon(Icons.arrow_forward, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🔥 Input Style = เหมือน Login
  Widget _buildInput(
    TextEditingController controller,
    String hint, {
    bool required = false,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      keyboardType: keyboardType,
      validator: required
          ? (value) => value == null || value.isEmpty ? "จำเป็นต้องกรอก" : null
          : null,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white, // 🔥 เหมือน login
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _genderButton(String label, String value, {bool fullWidth = false}) {
    final selected = _gender == value;

    return GestureDetector(
      onTap: () => setState(() => _gender = value),
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1CA7A6) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
