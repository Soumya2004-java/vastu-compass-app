import 'dart:io';

import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String developerName = 'Soumyadeep Jana';
  static const String developerRole = 'Softwere Developer';
  static const String developerEmail = 'soumya191208@gmail.com';
  static const String developerWebsite = 'www.vastucompass.app';
  static const String appName = 'Vastu Compass';
  static const String appVersion = '1.0.0';
  static const String appBuild = '1';
  static const String appPackageId = 'com.example.vastucompass';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Application'), centerTitle: true),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D1B2A), Color(0xFF1B263B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _sectionCard(
              title: 'App Overview',
              icon: Icons.info_outline_rounded,
              children: [
                _detailRow('Application', appName),
                _detailRow('Version', '$appVersion ($appBuild)'),
                _detailRow('Package ID', appPackageId),
                _detailRow('Platform', Platform.operatingSystem),
              ],
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: 'Release Details',
              icon: Icons.rocket_launch_rounded,
              children: [
                _detailRow('Release Channel', 'Production'),
                _detailRow('Build Type', 'Flutter Release APK/IPA'),
                _detailRow(
                  'Compass Engine',
                  'Hardware sensor + manual mode',
                ),
                _detailRow('PDF Export', 'Enabled'),
              ],
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: 'Developer Details',
              icon: Icons.badge_rounded,
              children: [
                _detailRow('Developer', developerName),
                _detailRow('Role', developerRole),
                _detailRow('Email', developerEmail),
                _detailRow('Website', developerWebsite),
              ],
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: 'Core Features',
              icon: Icons.checklist_rounded,
              children: const [
                _BulletLine('Layout image insertion and alignment'),
                _BulletLine('4-point manual center detection'),
                _BulletLine('Quick alignment controls'),
                _BulletLine('Compass heading with auto/manual mode'),
                _BulletLine('Save and share aligned layout as PDF'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0x99112538),
        border: Border.all(color: const Color(0x3342B6D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF7DE3FF)),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Colors.white70)),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}
