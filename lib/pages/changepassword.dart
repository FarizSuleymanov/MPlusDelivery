import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/api_exception.dart';
import '../core/services.dart';
import '../util/returnmessages.dart';
import '../theme/styles.dart';
import '../widgets/widgets.dart';

class ChangePassword extends StatefulWidget {
  const ChangePassword({super.key});

  /// Returns an error message or null. Mirrors the server policy (min 8 chars, a letter and a digit).
  static String? validate(String oldPass, String newPass, String repeat) {
    if (oldPass.isEmpty) return 'Köhnə şifrə daxil etməlisiniz!';
    if (newPass.isEmpty) return 'Yeni şifrə daxil etməlisiz!';
    if (repeat.isEmpty) return 'Yeni şifrə(təkrar) daxil etməlisiz!';
    if (newPass != repeat) {
      return 'Yeni şifrə və təkrarı bir-birilə uyğun deyil!';
    }
    if (newPass.length < 8 ||
        !RegExp(r'\p{L}', unicode: true).hasMatch(newPass) ||
        !RegExp(r'\d').hasMatch(newPass)) {
      return 'Yeni şifrə ən azı 8 simvol olmalı, hərf və rəqəm daxil etməlidir!';
    }
    if (newPass == oldPass) {
      return 'Yeni şifrə köhnə şifrədən fərqli olmalıdır!';
    }
    return null;
  }

  @override
  State<ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends State<ChangePassword> {
  final TextEditingController txtOldPassword = TextEditingController();
  final TextEditingController txtNewPassword = TextEditingController();
  final TextEditingController txtNewControlPassword = TextEditingController();
  bool isBusy = false;

  @override
  void dispose() {
    txtOldPassword.dispose();
    txtNewPassword.dispose();
    txtNewControlPassword.dispose();
    super.dispose();
  }

  Future<void> changePassword() async {
    if (isBusy) return;
    final message = ChangePassword.validate(
        txtOldPassword.text, txtNewPassword.text, txtNewControlPassword.text);
    if (message != null) {
      ReturnMessages(context).showSnackBar(message, 0);
      return;
    }
    setState(() => isBusy = true);
    try {
      await Services.api.post('v1/account/change-password', {
        'oldPassword': txtOldPassword.text,
        'newPassword': txtNewPassword.text,
      });
      // The server revokes all refresh tokens on a password change: sign in again.
      final messenger = ScaffoldMessenger.maybeOf(context);
      await Services.auth.logout();
      Services.navigatorKey.currentState
          ?.pushNamedAndRemoveUntil('/login', (_) => false);
      messenger?.showSnackBar(const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Şifrə dəyişdirildi! Yenidən daxil olun.',
              style: TextStyle(fontSize: 20))));
    } on ApiException catch (e) {
      if (!mounted) return;
      // The server answers in English; translate the one error the user can cause.
      final text = e.kind == ApiErrorKind.badRequest &&
              e.message.toLowerCase().contains('old password is incorrect')
          ? 'Köhnə şifrə doğru deyil!'
          : e.message;
      ReturnMessages(context).showSnackBar(text, 0);
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Şifrə dəyişdirilməsi")),
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 600),
                  decoration: BoxDecoration(
                      color: Colors.white.withAlpha(75),
                      borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Widgets().getTextFormField(
                            txtOldPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Köhnə şifrə",
                            '*********',
                            false,
                            true),
                        const SizedBox(height: 10),
                        Widgets().getTextFormField(
                            txtNewPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Yeni şifrə",
                            '*********',
                            false,
                            true),
                        const SizedBox(height: 10),
                        Widgets().getTextFormField(
                            txtNewControlPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Yeni şifrə(təkrar)",
                            '*********',
                            false,
                            true),
                        const SizedBox(height: 10),
                        isBusy
                            ? const CircularProgressIndicator()
                            : Widgets().getElevatedButton('Dəyişdir', () {
                                changePassword();
                              }, Styles.defaultWidgetForeColor)
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
