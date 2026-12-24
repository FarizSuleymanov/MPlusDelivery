import 'package:material_ui/material_ui.dart';
import '../core/services.dart';
import '../util/driver_settings.dart';
import 'changepassword.dart';

enum _MenuItem { changePassword, logout }

/// Change password and sign out.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key});

  Future<void> _logout(BuildContext context) async {
    final nav = Navigator.of(context);
    await Services.auth.logout();
    DriverSettings.instance.invalidate();
    nav.pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuItem>(
      icon: Icon(Icons.expand_circle_down,
          size: 30, color: Theme.of(context).colorScheme.primary),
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
    );
  }
}
