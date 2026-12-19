import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/api_exception.dart';
import '../../core/server_config.dart';
import '../../core/services.dart';
import '../../theme/styles.dart';
import '../../util/returnmessages.dart';
import '../../widgets/widgets.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final txtUsername = TextEditingController();
  final txtPassword = TextEditingController();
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
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
            image: AssetImage('assets/login.png'), fit: BoxFit.cover),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.only(left: 35, top: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'M+ Delivery',
                            style: TextStyle(
                                color: Color(0xff24496b),
                                fontSize: 43,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      IconButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/settings'),
                          icon: const Icon(
                            Icons.settings,
                            color: Colors.white,
                            size: 40,
                          ))
                    ],
                  ),
                ),
                const Expanded(child: SizedBox()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Container(
                    decoration: BoxDecoration(
                        color: Styles.scaffoldBackgroundColorLightMode
                            .withAlpha(225),
                        borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Container(
                      margin: const EdgeInsets.only(left: 25, right: 25),
                      child: Column(
                        children: [
                          Widgets().getTextFormField(
                              txtUsername,
                              (newValue) {},
                              [],
                              Icons.person,
                              'İstifadəçi',
                              'İstifadəçi adınızı daxil edin',
                              false,
                              false),
                          const SizedBox(height: 20),
                          Widgets().getTextFormField(
                              txtPassword,
                              (newValue) => login(),
                              [],
                              Icons.password,
                              'Şifrə',
                              'Şifrənizi daxil edin',
                              false,
                              true),
                          const SizedBox(height: 25),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Daxil ol',
                                style: TextStyle(
                                    fontSize: 27, fontWeight: FontWeight.w700),
                              ),
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Styles.defaultWidgetForeColor,
                                child: isBusy
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 3))
                                    : IconButton(
                                        color: Colors.white,
                                        onPressed: login,
                                        icon: const Icon(Icons.arrow_forward)),
                              )
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Expanded(child: SizedBox()),
                Center(
                  child: Text(version,
                      style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
