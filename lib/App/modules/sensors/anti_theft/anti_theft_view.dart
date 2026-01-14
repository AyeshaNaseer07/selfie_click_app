import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:proximity_sensor/proximity_sensor.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:ui_design/App/service/alarm_service.dart';
import 'package:ui_design/App/modules/selfie_click/lock_screen_view.dart';

class AntiTheftView extends StatefulWidget {
  const AntiTheftView({super.key});

  @override
  State<AntiTheftView> createState() => _AntiTheftViewState();
}

class _AntiTheftViewState extends State<AntiTheftView> {
  // Common flags
  bool isArmed = false;
  bool alarmTriggered = false;
  bool _isLoading = false;

  // Proximity sensor
  bool isNear = false;
  StreamSubscription<int>? _proximitySub;

  // Motion sensor
  late StreamSubscription _accelSub;
  double x = 0.0, y = 0.0, z = 0.0;
  double baseX = 0.0, baseY = 0.0, baseZ = 0.0;

  final double thresholdX = 10.0;
  final double thresholdY = 10.0;
  final double thresholdZ = 10.0;

  @override
  void initState() {
    super.initState();
    AlarmService();

    _startProximityListener();

    // ignore: deprecated_member_use
    _accelSub = accelerometerEvents.listen((event) {
      x = event.x;
      y = event.y;
      z = event.z;

      if (!isArmed || alarmTriggered) return;

      final dx = (x - baseX).abs();
      final dy = (y - baseY).abs();
      final dz = (z - baseZ).abs();

      if (dx > thresholdX || dy > thresholdY || dz > thresholdZ) {
        _triggerAlarm();
      }

      setState(() {});
    });
  }

  void _startProximityListener() {
    _proximitySub = ProximitySensor.events.listen((event) {
      if (!isArmed || alarmTriggered) return;

      isNear = event > 0;
      if (isNear) {
        _triggerAlarm();
      }

      setState(() {});
    });
  }

  void _triggerAlarm() {
    alarmTriggered = true;
    AlarmService().playAlarm();
    setState(() {});
  }

  Future<void> _activateAlarm() async {
    setState(() => _isLoading = true);

    baseX = x;
    baseY = y;
    baseZ = z;

    setState(() {
      isArmed = true;
      alarmTriggered = false;
      _isLoading = false;
    });
  }

  Future<void> _deactivateAlarm() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => LockScreen(isDeactivationMode: true, onUnlock: () {}),
    );

    if (result == true) {
      setState(() => _isLoading = true);

      AlarmService().stopAlarm();

      setState(() {
        isArmed = false;
        alarmTriggered = false;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Anti-theft alarm deactivated"),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  void dispose() {
    _proximitySub?.cancel();
    _accelSub.cancel();
    AlarmService().stopAlarm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Anti-theft Sensor")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Card(
              color: isArmed ? Colors.redAccent : Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      isArmed ? Icons.lock : Icons.lock_open,
                      color: Colors.white,
                      size: 60,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      isArmed
                          ? (alarmTriggered
                                ? "ALARM TRIGGERED!"
                                : "ALARM ACTIVATED")
                          : "ALARM DEACTIVATED",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : (isArmed ? _deactivateAlarm : _activateAlarm),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: 50.w,
                          vertical: 15.h,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30.r),
                        ),
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20.h,
                              width: 20.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  isArmed ? Colors.redAccent : Colors.green,
                                ),
                              ),
                            )
                          : Text(
                              isArmed ? "DE-ACTIVATE" : "ACTIVATE",
                              style: TextStyle(
                                color: isArmed
                                    ? Colors.redAccent
                                    : Colors.green,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 30.h),
            const Text(
              "Motion Sensor Values",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _axisTile("X", x, thresholdX, Colors.blue),
                _axisTile("Y", y, thresholdY, Colors.green),
                _axisTile("Z", z, thresholdZ, Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _axisTile(String axis, double value, double threshold, Color color) {
    return Column(
      children: [
        Text(axis),
        Text(
          value.toStringAsFixed(2),
          style: TextStyle(fontSize: 16, color: color),
        ),
        Text("Threshold: $threshold", style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
