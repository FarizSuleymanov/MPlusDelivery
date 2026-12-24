import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/api_exception.dart';
import '../../core/credential_store.dart';
import '../../core/server_config.dart';
import '../../core/services.dart';
import '../../util/returnmessages.dart';
import '../../widgets/password_field.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final txtUsername = TextEditingController();
  final txtPassword = TextEditingController();
  static const credentials = CredentialStore();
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
    if (isLoading) return Container();
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    // Text and icons that sit directly on the background picture.
    final onImage = isDark ? Colors.white : const Color(0xff24496b);
    return Container(
      decoration: BoxDecoration(
        image: DecorationImage(
            image: const AssetImage('assets/login.png'),
            fit: BoxFit.cover,
            colorFilter: isDark
                ? const ColorFilter.mode(Color(0xb3000000), BlendMode.darken)
                : null),
      ),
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
                          _header(context, onImage),
                          const Spacer(),
                          _form(scheme),
                          const Spacer(),
                          Text(version,
                              style: const TextStyle(color: Colors.white)),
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

  Widget _header(BuildContext context, Color onImage) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(35, 16, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'M+ Delivery',
                style: TextStyle(
                    color: onImage, fontSize: 43, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          // Filled, so it stays visible on the picture.
          IconButton.filled(
            tooltip: 'Nizamlamalar',
            style: IconButton.styleFrom(
                backgroundColor: scheme.surface,
                foregroundColor: scheme.primary),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _form(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Material(
        color: scheme.surface.withAlpha(235),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: txtUsername,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'İstifadəçi',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: txtPassword,
                label: 'Şifrə',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => login(),
              ),
              CheckboxListTile(
                value: rememberMe,
                onChanged: (value) {
                  setState(() => rememberMe = value ?? false);
                  if (!rememberMe) credentials.clear();
                },
                title: const Text('Yadda saxla'),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                onPressed: isBusy ? null : login,
                child: isBusy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3))
                    : const Text('Daxil ol', style: TextStyle(fontSize: 20)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
