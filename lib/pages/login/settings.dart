import '../../widgets/app_bar_parts.dart';
import '../../widgets/app_background.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/server_config.dart';
import '../../util/returnmessages.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final txtServerLink = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    txtServerLink.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final url = await ServerConfig.read();
    if (mounted) txtServerLink.text = url;
  }

  Future<void> _save() async {
    final url = ServerConfig.normalize(txtServerLink.text);
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      ReturnMessages(context).showSnackBar(
          'Server ünvanı http:// və ya https:// ilə başlamalıdır!', 0);
      return;
    }
    await ServerConfig.save(url);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
    ReturnMessages(context).showSnackBar('Yadda saxlanıldı', 1);
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
        asset: AppBackground.settings,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const AppTitle('Nizamlamalar'),
            leading: IconButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/login'),
              icon: const SquareIcon(Icons.arrow_back),
            ),
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: txtServerLink,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      onSubmitted: (_) => _save(),
                      decoration: const InputDecoration(
                        labelText: 'Server',
                        helperText: 'Məsələn: http://192.168.1.10:5000',
                        helperMaxLines: 3,
                        prefixIcon: Icon(Icons.dns_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save),
                      label: const Text('Yadda saxla'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }
}
