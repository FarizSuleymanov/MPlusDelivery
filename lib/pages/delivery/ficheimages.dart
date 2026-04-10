import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mplusdelivery/theme/styles.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/util/utils.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../model/userparams.dart';
import '../../widgets/widgets.dart';
import 'dart:typed_data';

class FicheImages extends StatefulWidget {
  const FicheImages(this.companyData, this.fiche, this.clientCode, {super.key});

  final CompanyData companyData;
  final Fiche fiche;
  final String clientCode;

  @override
  State<FicheImages> createState() => _FicheImagesState();
}

class _FicheImagesState extends State<FicheImages> {
  bool isLoading = false;

  getPictureFromCamera() async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);
    Uint8List? imagebytes =
        await FlutterImageCompress.compressWithFile(photo!.path, quality: 60);
    setState(() {
      widget.fiche.pointFicheImages.add(imagebytes!);
    });
  }

  saveDoc() async {
    ShowAlertDialog().showYesNoDialog(
        context, 'Xəbərdarlıq', 'Bu sənəd təhvil verilməsinə əminsinizmi?',
        () async {
      setState(() {
        isLoading = true;
      });
      bool result = await Utils().saveFiche(
          context, widget.companyData, widget.fiche, 3, widget.clientCode);
      if (result && mounted) {
        ReturnMessages().showSnackBar(context, 'Sənəd təhvil verildi!', 1);
        Navigator.pop(context);
      } else if (mounted) {
        ReturnMessages()
            .showSnackBar(context, 'Xəta baş verdi. Yenidən yoxlayın!', 0);
      }
      setState(() {
        isLoading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qaimə surətləri'),
      ),
      body: !isLoading
          ? Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Center(
                        child: Text(
                      'Seriya: ${widget.fiche.series} Sıra: ${widget.fiche.number}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                      textAlign: TextAlign.center,
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Center(
                        child: Text(
                      'Təhvil verdiyiniz qaimənin şəkillərini əlavə edin',
                      style: TextStyle(fontSize: 18),
                      textAlign: TextAlign.center,
                    )),
                  ),
                  Expanded(
                    child: Scaffold(
                      floatingActionButton: FloatingActionButton(
                        onPressed: () => getPictureFromCamera(),
                        backgroundColor: Colors.blue,
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                        ),
                      ),
                      body: Container(
                          decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(15)),
                          child: ListView.separated(
                            scrollDirection: Axis.vertical,
                            itemCount: widget.fiche.pointFicheImages.length,
                            itemBuilder: (BuildContext context, int index) {
                              return GestureDetector(
                                  onLongPress: () async {
                                    await ShowAlertDialog().removeImageFromList(
                                        context,
                                        widget.fiche.pointFicheImages,
                                        index);
                                    if (!mounted) return;
                                    setState(() {});
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(15.0),
                                    child: Image.memory(
                                        widget.fiche.pointFicheImages[index]),
                                  ));
                            },
                            separatorBuilder:
                                (BuildContext context, int index) =>
                                    const Divider(),
                          )),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Widgets().getElevatedButton('Təhvil ver', () {
                      if (widget.fiche.pointFicheImages.isNotEmpty) {
                        saveDoc();
                      } else {
                        ReturnMessages()
                            .showSnackBar(context, 'Şəkil əlavə edilməyib!', 0);
                      }
                    }, Styles.defaultWidgetForeColor),
                  )
                ],
              ),
            )
          : Center(child: Widgets().setLoading('Təhvil verilir...')),
    );
  }
}
