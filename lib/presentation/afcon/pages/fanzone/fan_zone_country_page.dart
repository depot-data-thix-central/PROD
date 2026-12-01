import 'package:flutter/material.dart';

class FanZoneCountryPage extends StatelessWidget {
  final String iso;
  const FanZoneCountryPage({super.key, required this.iso});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(iso.toUpperCase()),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Text(
          'Zone : ${iso.toUpperCase()}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
