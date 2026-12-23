import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ftpconnect/ftpconnect.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../core/api_exception.dart';
import '../core/services.dart';
import '../model/fiche.dart';
import 'api_errors.dart';
import 'driver_settings.dart';
import 'geo.dart';
import 'returnmessages.dart';

class Utils {
  /// Current GPS position, or null (with a snackbar) when location is unavailable.
  /// [accuracyMeters] is the GPSAccuracy setting; it selects the requested GPS accuracy.
  Future<Position?> getCurrentLocation(BuildContext context,
      {int accuracyMeters = 50,
      bool silent = false,
      Duration timeout = const Duration(seconds: 20)}) async {
    void fail(String text) {
      if (!silent && context.mounted) {
        ReturnMessages(context).showSnackBar(text, 0);
      }
    }

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        fail('Location services are disabled.');
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          fail('Location permissions are denied');
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        fail(
            'Location permissions are permanently denied, we cannot request permissions.');
        return null;
      }

      return await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(
        accuracy: accuracyForMeters(accuracyMeters),
        timeLimit: timeout,
      ));
    } on TimeoutException {
      fail('GPS məlumatı alına bilmədi!');
    } catch (e) {
      debugPrint('getCurrentLocation failed: $e');
      fail('GPS məlumatı alına bilmədi!');
    }
    return null;
  }

  /// Uploads [listImages] to the company FTP server as `<ficheNumber>_<index>.jpg`.
  /// Returns false (after telling the user) on any failure.
  Future<bool> uploadFilesToFTPServer(BuildContext context,
      List<Uint8List> listImages, String ficheNumber) async {
    final DriverSettingsData s;
    try {
      s = await DriverSettings.instance.get();
    } on ApiException catch (e) {
      reportError(context, e);
      return false;
    }

    final ftpConnect = FTPConnect(
      s.ftpServer,
      port: s.ftpPort,
      user: s.ftpUser,
      pass: s.ftpPassword,
      showLog: false, // the log contains the credentials
    );
    final tempFiles = <File>[];
    try {
      await ftpConnect.connect();
      final tempDir = await getTemporaryDirectory();
      for (var i = 0; i < listImages.length; i++) {
        final file = File('${tempDir.path}/${ficheNumber}_$i.jpg');
        tempFiles.add(file);
        await file.writeAsBytes(listImages[i], flush: true);

        // One retry, same remote file name.
        var ok = false;
        try {
          ok = await ftpConnect.uploadFile(file);
        } catch (e) {
          debugPrint('FTP upload failed, retrying: $e');
        }
        if (!ok) ok = await ftpConnect.uploadFile(file);
        if (!ok) return false;
      }
      return true;
    } catch (e) {
      debugPrint('FTP upload failed: $e');
      if (context.mounted) {
        await ReturnMessages(context).showErrorDialog(e.toString());
      }
      return false;
    } finally {
      try {
        await ftpConnect.disconnect();
      } catch (e) {
        debugPrint('FTP disconnect failed: $e');
      }
      for (final f in tempFiles) {
        try {
          if (await f.exists()) await f.delete();
        } catch (e) {
          debugPrint('Temp file delete failed: $e');
        }
      }
    }
  }

  /// Uploads the fiche images (if any) and saves the fiche with [sharingStatus].
  /// Returns false on failure (the user has been informed).
  Future<bool> saveFiche(BuildContext context, Fiche fiche, int sharingStatus,
      String clientCode) async {
    if (fiche.pointFicheImages.isNotEmpty) {
      final ficheNumber = '${fiche.series}_${fiche.number}';
      final ok = await uploadFilesToFTPServer(
          context, fiche.pointFicheImages, ficheNumber);
      if (!ok) return false;
    }
    if (!context.mounted) return false;

    final pos = await getCurrentLocation(context,
        silent: true, timeout: const Duration(seconds: 8));
    if (!context.mounted) return false;

    // Images are not part of the JSON (Fiche.toJson skips them).
    final body = <String, dynamic>{
      'fiche': fiche,
      'sharingStatus': sharingStatus,
      'clientCode': clientCode,
      if (pos != null) 'latitude': pos.latitude,
      if (pos != null) 'longitude': pos.longitude,
    };
    try {
      // dapi writes the Logo documents before answering and waits up to 150 s
      // for them, so the app must not give up earlier.
      await Services.api.post(
          'LocationPoints/SaveFiche', body, const Duration(seconds: 180));
    } catch (e) {
      reportError(context, e);
      return false;
    }
    fiche.pointFicheImages = [];
    return true;
  }

  Future<Uint8List?> compressImage(
    String path, {
    int quality = 60,
    int maxWidth = 1280,
  }) async {
    final bytes = await File(path).readAsBytes();

    // Ağır iş ayrı isolate-də gedir ki, UI donmasın
    return Isolate.run(() {
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return null;

      // EXIF-ə görə şəkli düz çevirir (telefon kamerası şəkilləri üçün vacibdir)
      image = img.bakeOrientation(image);

      // Ölçünü kiçildir (fayl həcmini ən çox bu azaldır)
      if (image.width > maxWidth) {
        image = img.copyResize(image, width: maxWidth);
      }

      return img.encodeJpg(image, quality: quality);
    });
  }
}
