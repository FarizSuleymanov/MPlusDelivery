import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../widgets/widgets.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  TextEditingController txtServerLink = TextEditingController();

  saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', txtServerLink.text);
    if (mounted) {
      Navigator.pushNamed(context, '/login');
      ReturnMessages(context).showSnackBar( 'Yadda saxlanıldı', 1);
    }
  }

  loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    txtServerLink.text = prefs.getString('server') ?? '';
  }

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nizamlamalar'),
leading: IconButton(
  onPressed: (){Navigator.pushNamed(context,'/login');},
  icon: const Icon(Icons.arrow_back),
),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          saveSettings();
        },
        child: const Icon(
          Icons.save,
          color: Colors.white,
        ),
      ),
      body: Center(
        child: SizedBox(
          height: double.infinity,
          child: SingleChildScrollView(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(
                children: [
                  Padding(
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
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
