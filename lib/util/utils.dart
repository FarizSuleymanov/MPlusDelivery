import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:date_format/date_format.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ftpconnect/ftpconnect.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/model/userparams.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../model/fiche.dart';
import 'api.dart';
import 'package:image/image.dart' as img;

class Utils {
  String encryptData(String clearData, String keyWord) {
    String tempKeyWord = List.generate(
      (clearData.length / keyWord.length).ceil() + 1,
      (index) => keyWord,
    ).join();
    String encryptedData = "";

    for (int i = 0; i < clearData.length; i++) {
      var dataCharToDecimal = clearData[i].codeUnitAt(0);
      var keyCharToDecimal = tempKeyWord[i].codeUnitAt(0);

      if (dataCharToDecimal + keyCharToDecimal < 127) {
        encryptedData +=
            String.fromCharCode(dataCharToDecimal + keyCharToDecimal);
      } else {
        encryptedData +=
            String.fromCharCode(dataCharToDecimal + keyCharToDecimal - 96);
      }
    }
    return base64.encode(utf8.encode(encryptedData));
  }

  String decryptData(String encryptedBase64Data, String keyWord) {
    String decodedData = utf8.decode(base64.decode(encryptedBase64Data));

    String tempKeyWord = List.generate(
      (decodedData.length / keyWord.length).ceil() + 1,
      (index) => keyWord,
    ).join();

    String decryptedData = "";

    for (int i = 0; i < decodedData.length; i++) {
      var dataCharToDecimal = decodedData[i].codeUnitAt(0);
      var keyCharToDecimal = tempKeyWord[i].codeUnitAt(0);

      if (dataCharToDecimal - keyCharToDecimal > 31) {
        decryptedData +=
            String.fromCharCode(dataCharToDecimal - keyCharToDecimal);
      } else {
        decryptedData +=
            String.fromCharCode(96 + dataCharToDecimal - keyCharToDecimal);
      }
    }
    return decryptedData;
  }

  List<GridColumn> getGridColumns(List list) {
    List<GridColumn> columns = [];
    list.map((e) {
      columns.add(GridColumn(
          columnName: e['key'],
          visible: e['visible'],
          label: Container(
              padding: const EdgeInsets.all(16.0),
              alignment: Alignment.center,
              child: Text(
                e['value'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ))));
    }).toList();
    return columns;
  }

  setDatePickerValue(
      TextEditingController txtDate, BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: const Locale('en', 'GB'),
    );
    if (pickedDate != null) {
      txtDate.text = formatDate(pickedDate, [dd, '.', mm, '.', yyyy]);
    }
  }

  setTimePickerValue(
      TextEditingController txtTime, BuildContext context) async {
    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      String minute_ = '0' + pickedTime.minute.toString();
      minute_ = minute_.substring(minute_.length - 2, minute_.length);

      String hour_ = '0' + pickedTime.hour.toString();
      hour_ = hour_.substring(hour_.length - 2, hour_.length);

      txtTime.text = '$hour_:$minute_';
    }
  }

  getDateFormatForInsert(String strDate) {
    return strDate.substring(6) +
        strDate.substring(3, 5) +
        strDate.substring(0, 2);
  }

  Future<Position> getCurrentLocation(BuildContext context) async {
    bool serviceEnabled;
    LocationPermission permission;
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled && context.mounted) {
      return ReturnMessages(context)
          .showSnackBar( 'Location services are disabled.', 0);
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied && context.mounted) {
        return ReturnMessages(context)
            .showSnackBar( 'Location permissions are denied', 0);
      }
    }

    if (permission == LocationPermission.deniedForever && context.mounted) {
      return ReturnMessages(context).showSnackBar(

          'Location permissions are permanently denied, we cannot request permissions.',
          0);
    }
    return await Geolocator.getCurrentPosition();
  }

  Future<bool> uploadFilesToFTPServer(
      BuildContext context,
      CompanyData companyData,
      List<Uint8List> listImages,
      String ficheNumber) async {
    bool result = false;
    String ftpServer = "", ftpUser = "", ftpPass = "";
    int ftpPort = 21;
    String url_ = "${companyData.serverName}Settings/GetParameters";
    Response response =
        await API().post_(context, url_, {}, companyData.userToken);
    if (response.statusCode == 200) {
      List list = jsonDecode(response.body) as List;
      list.map((e) {
        switch (e['name']) {
          case 'FTPServer':
            ftpServer = e['value'];
          case 'FTPUser':
            ftpUser = e['value'];
          case 'FTPassword':
            ftpPass = e['value'];
          case 'FTPPort':
            ftpPort = int.parse(e['value']);
        }
      }).toList();

      FTPConnect ftpConnect = FTPConnect(
        ftpServer,
        port: ftpPort,
        user: ftpUser,
        pass: ftpPass,
        showLog: true,
      );

      try {
        await ftpConnect.connect();

        Directory tempDir = await getTemporaryDirectory();
        int indexImage = 0;
        for (Uint8List imageData in listImages) {
          File file =
              await File('${tempDir.path}/${ficheNumber}_$indexImage.jpg')
                  .create();
          await file.writeAsBytes(imageData as List<int>);
          bool res = false;
          try {
            res = await ftpConnect.uploadFile(file);
          } catch (e) {
            indexImage++;
            File file1 =
                await File('${tempDir.path}/${ficheNumber}_$indexImage.jpg')
                    .create();
            await file1.writeAsBytes(imageData as List<int>);
            try {
              res = await ftpConnect.uploadFile(file1);
            } catch (e) {
              indexImage++;
              File file2 =
                  await File('${tempDir.path}/${ficheNumber}_$indexImage.jpg')
                      .create();
              await file2.writeAsBytes(imageData as List<int>);
              res = await ftpConnect.uploadFile(file2);
            }
          }

          if (!res) {
            await ftpConnect.disconnect();
            return false;
          }

          indexImage++;
        }

        result = true;
        await ftpConnect.disconnect();
      } catch (e) {
        ReturnMessages(context).showErrorDialog(e.toString());
        return false;
      }

      // final client = FtpClient(
      //   socketInitOptions: FtpSocketInitOptions(
      //     host: ftpServer,
      //     port: 21,
      //   ),
      //   authOptions: FtpAuthOptions(
      //     username: ftpUser,
      //     password: ftpPass,
      //   ),
      //   logCallback: print,
      // );
      // await client.connect();
      //
      // try {
      //   for (Uint8List imageData in listImages) {
      //     File file =
      //         await File('${tempDir.path}/${ficheNumber}_$indexImage.jpg')
      //             .create();
      //     await file.writeAsBytes(imageData as List<int>);
      //
      //     client.fs.uploadFile(file, imageData);
      //     bool res = await ftpConnect.uploadFileWithRetry(file, pRetryCount: 2);
      //     indexImage++;
      //     if (!res) {
      //       await ftpConnect.disconnect();
      //       return false;
      //     }
      //   }
      // } catch (e) {
      //   // maybe server doesn't support MLSD
      //   print(e);
      // }
    } else {
      return result;
    }

    return result;
  }

  Future<bool> downloadImages(String ficheNo) async {
    return false;
  }

  Future<bool> saveFiche(BuildContext context, CompanyData companyData,
      Fiche fiche, int sharingStatus, String clientCode) async {
    bool result = false;
    if (fiche.pointFicheImages.isNotEmpty) {
      String ficheNumber = '${fiche.series}_${fiche.number}';
      bool resultFTP = await Utils().uploadFilesToFTPServer(
          context, companyData, fiche.pointFicheImages, ficheNumber);
      if (!resultFTP) {
        return false;
      }
    }

    fiche.pointFicheImages = [];
    Map body = {
      "fiche": fiche,
      "sharingStatus": sharingStatus,
      "clientCode": clientCode
    };

    String url_ = "${companyData.serverName}LocationPoints/SaveFiche";

    if (context.mounted) {
      Response response =
          await API().post_(context, url_, body, companyData.userToken);
      if (response.statusCode == 200) {
        result = true;
      } else {
        result = false;
      }
    }
    return result;
  }

  Future<bool> saveTransfer(
    BuildContext context,
    CompanyData companyData,
    Map body,
  ) async {
    bool result = false;
    String url_ = "${companyData.serverName}CarStock/SaveTransfer";

    if (context.mounted) {
      Response response =
          await API().post_(context, url_, body, companyData.userToken);
      if (response.statusCode == 200) {
        result = true;
      } else {
        result = false;
      }
    }
    return result;
  }

  //File - Write  and Read
  Future<File> get _licenseFile async {
    final path = await _filePath;
    return File('$path/license.dlv');
  }

  Future<String> get _filePath async {
    final directory = await getApplicationSupportDirectory();
    return directory.path;
  }

  writeToFile(String contents) async {
    File file = await _licenseFile;
    file.writeAsString(contents);
  }

  Future<String> readFromFile() async {
    try {
      File file = await _licenseFile;
      String contents = await file.readAsString();
      return contents;
    } catch (e) {
      // If encountering an error, return 0
      return '';
    }
  }

  String getStatusText(int status) {
    switch (status) {
      case 0:
        return 'Gözləmədə';
      case 1:
        return 'Yolda';
      case 2:
        return 'Ünvanda';
      case 3:
        return 'Çatdırılıb';
      case 4:
        return 'Silinib';
      case 5:
        return 'Ötürülüb';
      default:
        return '';
    }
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
