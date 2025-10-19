// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Odometer',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const OdometerScreen(),
    );
  }
}

class OdometerScreen extends StatefulWidget {
  const OdometerScreen({super.key});

  @override
  State<OdometerScreen> createState() => _OdometerScreenState();
}

class _OdometerScreenState extends State<OdometerScreen> {
  double distance = 0.0;
  Position? lastPosition;
  StreamSubscription<Position>? positionStream;
  String message = '';

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _startLocationUpdates();
    } else if (Platform.isWindows) {
      _windowsStub();
    } else {
      setState(() {
        message = 'Платформа не поддерживается';
      });
    }
  }

  Future<void> _startLocationUpdates() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Включи GPS, чтобы отслеживать расстояние')),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Разрешение на локацию отклонено. Нельзя отслеживать.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Разрешения навсегда отклонены. Зайди в настройки.')),
      );
      return;
    }

    // Запуск потока GPS (обновления при перемещении >1 м)
    positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 1,
      ),
    ).listen((Position position) {
      if (lastPosition != null) {
        distance += Geolocator.distanceBetween(
          lastPosition!.latitude,
          lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );
      }
      lastPosition = position;
      setState(() {});
    });
  }

  void _windowsStub() {
    // Затычка для Windows: просто сообщение
    setState(() {
      message = 'Тут ничего нет, ты на Винде, чувак';
    });
  }

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Odometer')),
      body: Center(
        child: Text(
          message.isNotEmpty ? message : '${distance.toStringAsFixed(2)} метров',
          style: const TextStyle(fontSize: 24),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}