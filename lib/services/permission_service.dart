import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

class PermissionService {
  // Meminta izin penyimpanan (Storage & Media)
  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      // Untuk Android 13 ke atas menggunakan izin media spesifik
      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();
      
      return statuses.values.any((status) => status.isGranted);
    } else {
      // Untuk iOS
      var status = await Permission.photos.request();
      return status.isGranted;
    }
  }

  // Meminta izin Kamera
  static Future<bool> requestCameraPermission() async {
    var status = await Permission.camera.request();
    return status.isGranted;
  }
}