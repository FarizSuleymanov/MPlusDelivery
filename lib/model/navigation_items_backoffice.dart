import 'package:material_ui/material_ui.dart';

enum NavigationItems { sharing, carstock, report, users, permissions, settings }

extension NavigationItemsExtensions on NavigationItems {
  IconData get icon {
    switch (this) {
      case NavigationItems.sharing:
        return Icons.share;
      case NavigationItems.carstock:
        return Icons.fire_truck;
      case NavigationItems.report:
        return Icons.info_outline;
      case NavigationItems.users:
        return Icons.person;
      case NavigationItems.permissions:
        return Icons.manage_accounts_rounded;
      case NavigationItems.settings:
        return Icons.settings;
    }
  }
}

extension NavigationItemsExtensions2 on NavigationItems {
  String get title {
    switch (this) {
      case NavigationItems.sharing:
        return 'Bölgü';
      case NavigationItems.carstock:
        return 'Maşın qalığı';
      case NavigationItems.report:
        return 'Hesabat';
      case NavigationItems.users:
        return 'İstifadəçilər';
      case NavigationItems.permissions:
        return 'Səlahiyyətlər';
      case NavigationItems.settings:
        return 'Nizamlamalar';
    }
  }
}

enum NavigationItemsLogistics { sharing, carstock, report }

extension NavigationItemsExtensionsLogistics on NavigationItemsLogistics {
  IconData get icon {
    switch (this) {
      case NavigationItemsLogistics.sharing:
        return Icons.share;
      case NavigationItemsLogistics.carstock:
        return Icons.fire_truck;
      case NavigationItemsLogistics.report:
        return Icons.info_outline;
    }
  }
}

extension NavigationItemsExtensions2Logistics on NavigationItemsLogistics {
  String get title {
    switch (this) {
      case NavigationItemsLogistics.sharing:
        return 'Bölgü';
      case NavigationItemsLogistics.carstock:
        return 'Maşın qalığı';
      case NavigationItemsLogistics.report:
        return 'Hesabat';
    }
  }
}
