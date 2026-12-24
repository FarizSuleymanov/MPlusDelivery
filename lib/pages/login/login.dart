import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/api_exception.dart';
import '../../core/credential_store.dart';
import '../../core/server_config.dart';
import '../../core/services.dart';
import '../../util/returnmessages.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_bar_parts.dart';
import '../../widgets/password_field.dart';
import 'splash_view.dart';

class Login extends StatefulWidget {
  const Login({this.minSplash = Duration.zero, super.key});

  /// How long the opening picture stays at least, on app start only.
  final Duration minSplash;

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final txtUsername = TextEditingController();
  final txtPassword = TextEditingController();
  static const credentials = CredentialStore();
  static bool _splashShown = false;
  bool rememberMe = false;
  String version = '';
  bool isLoading = true; // initial session check
  bool isBusy = false; // login request in flight

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    txtUsername.dispose();
    txtPassword.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (!_splashShown && widget.minSplash > Duration.zero) {
      _splashShown = true;
      await Future<void>.delayed(widget.minSplash);
      if (!mounted) return;
    }
    final info = await PackageInfo.fromPlatform();
    final server = await ServerConfig.read();
    if (!mounted) return;
    if (server.isEmpty) {
      Navigator.pushReplacementNamed(context, '/settings');
      return;
    }
    final session = await Services.auth.restore();
    if (!mounted) return;
    if (session != null) {
      Navigator.pushReplacementNamed(context, '/delivery');
      return;
    }
    final saved = await credentials.read();
    if (!mounted) return;
    if (saved != null) {
      txtUsername.text = saved.userName;
      txtPassword.text = saved.password;
      rememberMe = true;
    }
    setState(() {
      version = info.version;
      isLoading = false;
    });
  }

  Future<void> login() async {
    if (isBusy) return;
    final user = txtUsername.text.trim();
    final pass = txtPassword.text;
    if (user.isEmpty || pass.isEmpty) {
      ReturnMessages(context)
          .showSnackBar('İstifadəçi adı və şifrəni daxil edin!', 0);
      return;
    }
    setState(() => isBusy = true);
    try {
      await Services.auth.login(user, pass);
      try {
        rememberMe
            ? await credentials.write(user, pass)
            : await credentials.clear();
      } catch (e) {
        // Signing in matters more than remembering the fields.
        debugPrint('Saving the login failed: $e');
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/delivery');
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kind == ApiErrorKind.unauthorized) txtPassword.clear();
      ReturnMessages(context).showSnackBar(e.message, 0);
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const SplashView();
    return AppBackground(
      asset: 'assets/login_background.png',
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              // Scrolls when the keyboard leaves too little room.
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: IconButton(
                                tooltip: 'Nizamlamalar',
                                onPressed: () =>
                                    Navigator.pushNamed(context, '/settings'),
                                icon: const SquareIcon(Icons.settings),
                              ),
                            ),
                          ),
                          const Spacer(),
                          _form(),
                          const Spacer(),
                          Image.asset('assets/icon_on_login.png', height: 42),
                          const SizedBox(height: 8),
                          Text(version,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 14)),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Giriş',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(
            controller: txtUsername,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'İstifadəçi',
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 15),
          PasswordField(
            controller: txtPassword,
            label: 'Şifrə',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => login(),
          ),
          // Material: the tile paints its ink on it, above the picture.
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              value: rememberMe,
              onChanged: (value) {
                setState(() => rememberMe = value ?? false);
                if (!rememberMe) credentials.clear();
              },
              title: const Text('Yadda saxla'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.loginButton,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.loginButton,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56)),
            onPressed: isBusy ? null : login,
            child: isBusy
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3))
                : const Text('Daxil ol', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
