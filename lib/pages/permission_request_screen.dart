import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vastucompass/pages/home_screen.dart';
import 'package:vastucompass/widgets/permission_card.dart';

class PermissionRequestScreen extends StatefulWidget {
  const PermissionRequestScreen({super.key});

  @override
  State<PermissionRequestScreen> createState() =>
      _PermissionRequestScreenState();
}

class _PermissionRequestScreenState extends State<PermissionRequestScreen>
    with WidgetsBindingObserver {
  bool _locationPermission = false;
  bool _photoPermission = false;
  bool _isBusy = false;
  bool _isIosSimulator = false;

  bool get _allGranted =>
      (_locationPermission || _isIosSimulator) && _photoPermission;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncLocationStatus();
    }
  }

  Future<void> _bootstrap() async {
    await _detectSimulator();
    await _syncLocationStatus();
  }

  Future<void> _detectSimulator() async {
    if (!Platform.isIOS) return;
    final info = await DeviceInfoPlugin().iosInfo;
    if (!mounted) return;
    setState(() => _isIosSimulator = !info.isPhysicalDevice);
  }

  Future<void> _syncLocationStatus() async {
    if (_isIosSimulator) {
      if (!mounted) return;
      setState(() => _locationPermission = true);
      return;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    final granted =
        serviceEnabled &&
        (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse);

    if (!mounted) return;
    setState(() => _locationPermission = granted);
  }

  Future<void> _requestLocationAccess() async {
    if (_isBusy) return;
    if (_isIosSimulator) {
      setState(() => _locationPermission = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('iOS Simulator: location is bypassed for testing.'),
        ),
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      var serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      }

      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _locationPermission = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable Location Services.')),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        if (!mounted) return;
        setState(() => _locationPermission = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission denied. Enable it in app settings.',
            ),
          ),
        );
        return;
      }

      final granted =
          permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      if (!mounted) return;
      setState(() => _locationPermission = granted);
      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission is required.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _continue() async {
    await _syncLocationStatus();
    if (!mounted) return;
    if (!_allGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enable all required permissions to continue.'),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  Future<void> _enableAll() async {
    if (_isBusy) return;
    await _requestLocationAccess();
    if (!mounted) return;
    setState(() => _photoPermission = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D1B2A), Color(0xFF1B263B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const Text(
                  'Permissions',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Enable permissions so the app can detect direction and align your image accurately.',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 26),
                PermissionCard(
                  title: 'Location / Compass',
                  subtitle: _isIosSimulator
                      ? 'Simulator mode. Real compass requires physical device.'
                      : 'Connected to device location services and compass.',
                  icon: Icons.my_location_rounded,
                  value: _locationPermission,
                  onChanged: (value) async {
                    if (value) {
                      await _requestLocationAccess();
                    } else {
                      setState(() => _locationPermission = false);
                    }
                  },
                ),
                const SizedBox(height: 14),
                PermissionCard(
                  title: 'Photos / Gallery',
                  subtitle: 'Needed to insert and align your layout image.',
                  icon: Icons.photo_library_rounded,
                  value: _photoPermission,
                  onChanged: (value) =>
                      setState(() => _photoPermission = value),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _isBusy ? null : _enableAll,
                    icon: const Icon(Icons.done_all_rounded),
                    label: Text(_isBusy ? 'Connecting...' : 'Enable All'),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _allGranted ? _continue : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
