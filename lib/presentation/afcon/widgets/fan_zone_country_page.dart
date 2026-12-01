import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/afcon_ui_kit.dart';

class FanZoneCountryPage extends ConsumerStatefulWidget {
  final String iso;
  const FanZoneCountryPage({super.key, required this.iso});

  @override
  ConsumerState<FanZoneCountryPage> createState() => _FanZoneCountryPageState();
}

class _FanZoneCountryPageState extends ConsumerState<FanZoneCountryPage> {
  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return Scaffold(
      backgroundColor: AfcColors.bg,
      appBar: AppBar(
        backgroundColor: AfcColors.greenDeep,
        foregroundColor: Colors.white,
        title: Text(
          '${l.f('title')} · ${widget.iso.toUpperCase()}',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: Text(
          'Zone : ${widget.iso}',
          style: const TextStyle(color: AfcColors.text, fontSize: 16),
        ),
      ),
    );
  }
}
