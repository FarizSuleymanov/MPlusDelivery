import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mplusdelivery/theme/styles.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/util/utils.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../util/api_errors.dart';
import '../../widgets/widgets.dart';

class FicheImages extends StatefulWidget {
  const FicheImages(this.fiche, this.clientCode, {super.key});

  final Fiche fiche;
  final String clientCode;

  @override
  State<FicheImages> createState() => _FicheImagesState();
}

class _FicheImagesState extends State<FicheImages> {
  bool isLoading = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> getPictureFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo == null) return; // cancelled
      final imagebytes = await Utils().compressImage(photo.path, quality: 60);
      _deleteQuietly(photo.path);
      if (!mounted) return;
      if (imagebytes == null) {
        ReturnMessages(context).showSnackBar('Şəkil oxunmadı!', 0);
        return;
      }
      setState(() {
        widget.fiche.pointFicheImages.add(imagebytes);
      });
    } catch (e) {
      reportError(context, e);
    }
  }

  void _deleteQuietly(String path) {
    File(path).delete().catchError((Object e) {
      debugPrint('Temp photo delete failed: $e');
      return File(path);
    });
  }

  Future<void> saveDoc() async {
    await ShowAlertDialog().showYesNoDialog(
        context, 'Xəbərdarlıq', 'Bu sənəd təhvil verilməsinə əminsinizmi?',
        () async {
      setState(() {
        isLoading = true;
      });
      final result = await Utils()
          .saveFiche(context, widget.fiche, 3, widget.clientCode);
      if (!mounted) return;
      if (result) {
        ReturnMessages(context).showSnackBar('Sənəd təhvil verildi!', 1);
        Navigator.pop(context);
        return;
      }
      ReturnMessages(context)
          .showSnackBar('Xəta baş verdi. Yenidən yoxlayın!', 0);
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
                                        widget.fiche.pointFicheImages[index],
                                        cacheWidth: 800,
                                        gaplessPlayback: true),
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
                        ReturnMessages(context)
                            .showSnackBar('Şəkil əlavə edilməyib!', 0);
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
