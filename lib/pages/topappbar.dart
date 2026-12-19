import 'package:material_ui/material_ui.dart';
import '../core/services.dart';
import '../util/driver_settings.dart';
import '../theme/styles.dart';
import 'changepassword.dart';

enum _MenuItem { changePassword, logout }

/// Driver name + account menu (change password, sign out).
class TopAppBar extends StatelessWidget {
  const TopAppBar({super.key});

  Future<void> _logout(BuildContext context) async {
    final nav = Navigator.of(context);
    await Services.auth.logout();
    DriverSettings.instance.invalidate();
    nav.pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final name = Services.auth.session?.fullName ?? '';
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          PopupMenuButton<_MenuItem>(
            icon: Icon(Icons.expand_circle_down,
                size: 30, color: Styles.defaultWidgetForeColor),
            onSelected: (item) {
              switch (item) {
                case _MenuItem.changePassword:
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ChangePassword()));
                case _MenuItem.logout:
                  _logout(context);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: _MenuItem.changePassword,
                  child: ListTile(
                      leading: Icon(Icons.account_box),
                      title: Text('Şifrə dəyişdir'))),
              PopupMenuItem(
                  value: _MenuItem.logout,
                  child: ListTile(
                      leading: Icon(Icons.exit_to_app), title: Text('Çıxış'))),
            ],
          ),
        ],
      ),
    );
  }
}
