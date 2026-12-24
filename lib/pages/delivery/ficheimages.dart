import '../../widgets/app_bar_parts.dart';
import '../../widgets/app_background.dart';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/util/utils.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../theme/app_colors.dart';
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
        context, 'Təsdiq', '${widget.fiche.title} təhvil verilsin?', () async {
      setState(() {
        isLoading = true;
      });
      final result =
          await Utils().saveFiche(context, widget.fiche, 3, widget.clientCode);
      if (!mounted) return;
      if (result) {
        ReturnMessages(context).showSnackBar('Qaimə təhvil verildi!', 1);
        Navigator.pop(context);
        return;
      }
      ReturnMessages(context)
          .showSnackBar('Xəta baş verdi. Yenidən cəhd edin!', 0);
      setState(() {
        isLoading = false;
      });
    }, yes: 'Təhvil ver', no: 'Ləğv et');
  }

  Future<void> removePicture(int index) async {
    await ShowAlertDialog()
        .removeImageFromList(context, widget.fiche.pointFicheImages, index);
    if (!mounted) return;
    setState(() {});
  }

  void deliver() {
    if (widget.fiche.pointFicheImages.isNotEmpty) {
      saveDoc();
    } else {
      ReturnMessages(context).showSnackBar('Şəkil əlavə edilməyib!', 0);
    }
  }

  Widget _thumbnail(int index) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(widget.fiche.pointFicheImages[index],
              fit: BoxFit.cover, cacheWidth: 500, gaplessPlayback: true),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton.filled(
            tooltip: 'Şəkli sil',
            style: IconButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white),
            onPressed: () => removePicture(index),
            icon: const Icon(Icons.delete),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.fiche.pointFicheImages;
    return AppBackground(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const AppTitle('Qaimə şəkilləri'),
      ),
      bottomNavigationBar: isLoading
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(64, 48)),
                      onPressed: getPictureFromCamera,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Şəkil çək'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.done,
                          foregroundColor: Colors.white),
                      onPressed: deliver,
                      icon: const Icon(Icons.done_all),
                      label: const Text('Təhvil ver'),
                    ),
                  ],
                ),
              ),
            ),
      // One scroll view, so the header moves away when the font is large.
      body: !isLoading
          ? CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.fiche.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          images.isEmpty
                              ? 'Təhvil verdiyiniz qaimənin şəkillərini əlavə edin'
                              : 'Əlavə edilən şəkil: ${images.length}',
                          style: const TextStyle(fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(12),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8),
                    itemCount: images.length,
                    itemBuilder: (context, index) => _thumbnail(index),
                  ),
                ),
              ],
            )
          : Center(child: Widgets().setLoading('Təhvil verilir...')),
    ));
  }
}
