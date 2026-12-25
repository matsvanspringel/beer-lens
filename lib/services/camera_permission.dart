import 'package:flutter/services.dart';

const _channel = MethodChannel('beer_lens/camera');

/// Vraagt cameratoegang via MainActivity. Moet gebeuren voor Unity start:
/// anders krijgt Vuforia het antwoord niet en blijft het beeld zwart.
Future<bool> requestCameraPermission() async {
  try {
    return await _channel.invokeMethod<bool>('requestPermission') ?? false;
  } on PlatformException {
    return false;
  }
}
