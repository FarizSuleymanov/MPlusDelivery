import 'package:material_ui/material_ui.dart';
import '../../core/server_config.dart';
import '../../util/returnmessages.dart';
import '../../widgets/widgets.dart';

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
      ReturnMessages(context)
          .showSnackBar('Server ünvanı http:// və ya https:// ilə başlamalıdır!', 0);
      return;
    }
    await ServerConfig.save(url);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
    ReturnMessages(context).showSnackBar('Yadda saxlanıldı', 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nizamlamalar'),
        leading: IconButton(
          onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _save,
        child: const Icon(Icons.save, color: Colors.white),
      ),
      body: Center(
        child: SizedBox(
          height: double.infinity,
          child: SingleChildScrollView(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Widgets().getTextFormField(
                    txtServerLink,
                    (v) {},
                    [],
                    Icons.http,
                    'Server',
                    'Server yolunu qeyd edin',
                    false,
                    false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
