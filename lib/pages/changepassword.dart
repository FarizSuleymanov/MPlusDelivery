import '../widgets/app_bar_parts.dart';
import '../widgets/app_background.dart';
import 'package:material_ui/material_ui.dart';
import '../core/api_exception.dart';
import '../core/services.dart';
import '../util/returnmessages.dart';
import '../theme/app_colors.dart';
import '../widgets/password_field.dart';

class ChangePassword extends StatefulWidget {
  const ChangePassword({super.key});

  /// The password policy, shown as a checklist while typing.
  static List<(String, bool)> rules(String newPass, String repeat) => [
        ('Ən azı 8 simvol', newPass.length >= 8),
        ('Ən azı bir hərf', RegExp(r'\p{L}', unicode: true).hasMatch(newPass)),
        ('Ən azı bir rəqəm', RegExp(r'\d').hasMatch(newPass)),
        ('Təkrar eynidir', newPass.isNotEmpty && newPass == repeat),
      ];

  /// Returns an error message or null. Mirrors the server policy (min 8 chars, a letter and a digit).
  static String? validate(String oldPass, String newPass, String repeat) {
    if (oldPass.isEmpty) return 'Köhnə şifrəni daxil edin!';
    if (newPass.isEmpty) return 'Yeni şifrəni daxil edin!';
    if (repeat.isEmpty) return 'Yeni şifrəni təkrar daxil edin!';
    if (newPass != repeat) {
      return 'Yeni şifrə ilə təkrarı eyni deyil!';
    }
    if (newPass.length < 8 ||
        !RegExp(r'\p{L}', unicode: true).hasMatch(newPass) ||
        !RegExp(r'\d').hasMatch(newPass)) {
      return 'Yeni şifrə ən azı 8 simvol olmalı, hərf və rəqəm olmalıdır!';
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
          backgroundColor: AppColors.done,
          content: Text('Şifrə dəyişdirildi! Yenidən daxil olun.',
              style: TextStyle(fontSize: 20, color: Colors.white))));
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

  Widget _rule(String text, bool met) {
    final scheme = Theme.of(context).colorScheme;
    final color = met ? scheme.primary : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 18, color: color, semanticLabel: met ? 'hazır' : 'yoxdur'),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
        asset: AppBackground.settings,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const AppTitle("Şifrə dəyişdirilməsi")),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PasswordField(
                      controller: txtOldPassword,
                      label: 'Köhnə şifrə',
                      maxLength: 25,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    PasswordField(
                      controller: txtNewPassword,
                      label: 'Yeni şifrə',
                      maxLength: 25,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    PasswordField(
                      controller: txtNewControlPassword,
                      label: 'Təkrar şifrə',
                      maxLength: 25,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => changePassword(),
                    ),
                    const SizedBox(height: 12),
                    for (final (text, met) in ChangePassword.rules(
                        txtNewPassword.text, txtNewControlPassword.text))
                      _rule(text, met),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52)),
                      onPressed: isBusy ? null : changePassword,
                      child: isBusy
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 3))
                          : const Text('Dəyişdir',
                              style: TextStyle(fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }
}
