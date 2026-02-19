import 'package:flutter/material.dart';

class TermsPage extends StatelessWidget {
  static const String routeName = '/terms';

  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalPage(
      title: 'ข้อกำหนดการใช้งาน',
      sections: [
        _LegalSection(
          title: '1. การใช้บริการ',
          body:
              'ผู้ใช้งานต้องปฏิบัติตามกฎของสถานที่ และไม่ใช้เครื่องซัก/อบในลักษณะที่ก่อให้เกิดความเสียหาย',
        ),
        _LegalSection(
          title: '2. คะแนนสะสม',
          body: 'คะแนนสะสมมีอายุ 1 ปีนับจากวันที่ได้รับ และไม่สามารถแลกเปลี่ยนเป็นเงินสดได้',
        ),
        _LegalSection(
          title: '3. การเปลี่ยนแปลงเงื่อนไข',
          body: 'บริษัทขอสงวนสิทธิ์ในการแก้ไขเงื่อนไขโดยไม่ต้องแจ้งให้ทราบล่วงหน้า',
        ),
      ],
    );
  }
}

class PrivacyPage extends StatelessWidget {
  static const String routeName = '/privacy';

  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalPage(
      title: 'นโยบายความเป็นส่วนตัว',
      sections: [
        _LegalSection(
          title: '1. การเก็บรวบรวมข้อมูล',
          body: 'เราเก็บข้อมูลเท่าที่จำเป็นต่อการให้บริการและการยืนยันตัวตนเท่านั้น',
        ),
        _LegalSection(
          title: '2. การใช้ข้อมูล',
          body: 'ข้อมูลจะถูกใช้เพื่อปรับปรุงการให้บริการและการติดต่อสื่อสารกับผู้ใช้งาน',
        ),
        _LegalSection(
          title: '3. ความปลอดภัยของข้อมูล',
          body: 'เรามีมาตรการป้องกันข้อมูลไม่ให้เข้าถึงโดยไม่ได้รับอนุญาต',
        ),
      ],
    );
  }
}

class _LegalPage extends StatelessWidget {
  final String title;
  final List<_LegalSection> sections;

  const _LegalPage({
    required this.title,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFBFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1CA7A6),
        elevation: 0,
        centerTitle: true,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemBuilder: (context, index) {
          final section = sections[index];
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  section.body,
                  style: const TextStyle(color: Colors.black54, height: 1.4),
                ),
              ],
            ),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemCount: sections.length,
      ),
    );
  }
}

class _LegalSection {
  final String title;
  final String body;

  const _LegalSection({
    required this.title,
    required this.body,
  });
}
