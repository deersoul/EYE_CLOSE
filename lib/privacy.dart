import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'interface.dart' show fog, gold, ivory;

class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key});

  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  late final _policy = rootBundle.loadString('docs/privacy-policy.txt');

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff101316),
    appBar: AppBar(
      backgroundColor: const Color(0xff101316),
      foregroundColor: ivory,
      leading: const BackButton(),
      title: const Text('눈감아 개인정보처리방침', style: TextStyle(fontSize: 18)),
    ),
    body: SafeArea(
      child: FutureBuilder<String>(
        future: _policy,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('개인정보처리방침을 불러오지 못했습니다.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final blocks = snapshot.data!.trim().split(RegExp(r'\r?\n\r?\n'));
          return Scrollbar(
            child: SingleChildScrollView(
              primary: true,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SelectionArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final block in blocks.skip(1)) _paragraph(block),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _paragraph(String block) {
    final heading = RegExp(r'^\d+\. ').hasMatch(block);
    return Padding(
      padding: EdgeInsets.only(top: heading ? 16 : 0, bottom: 14),
      child: Semantics(
        header: heading,
        child: Text(
          block,
          style: TextStyle(
            color: heading ? gold : fog,
            fontFamily: heading ? 'GowunBatang' : 'GowunDodum',
            fontWeight: heading ? FontWeight.bold : FontWeight.normal,
            fontSize: heading ? 19 : 16,
            height: 1.65,
          ),
        ),
      ),
    );
  }
}
