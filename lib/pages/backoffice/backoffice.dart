import 'package:material_ui/material_ui.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:mplusdelivery/pages/backoffice/backsettings.dart';
import 'package:mplusdelivery/pages/backoffice/permissions/permissions.dart';
import 'package:mplusdelivery/pages/backoffice/report.dart';
import 'package:mplusdelivery/pages/backoffice/sharing/sharings.dart';
import 'package:mplusdelivery/pages/backoffice/users/users.dart';

import '../../model/navigation_items_backoffice.dart';
import '../../model/userparams.dart';
import '../../widgets/navigation_button_backoffice.dart';
import '../../widgets/widgets.dart';
import '../topappbar.dart';
import 'carstock.dart';

class BackOffice extends StatefulWidget {
  const BackOffice({super.key});

  @override
  State<BackOffice> createState() => _BackOfficeState();
}

class _BackOfficeState extends State<BackOffice> {
  int activeTab = 0;
  int selectedCompany = 0;
  bool isLoading = true;
  late UserParams userParams =
      UserParams(companyDataList: [], selectedCompanyIndex: 0);
  CompanyData companyData = CompanyData(
      userToken: '',
      userUID: '',
      userFullName: '',
      userRoll: 0,
      userCompanyName: '',
      serverName: '');

  pages() {
    switch (activeTab) {
      case 0:
        return Sharings(companyData, true);
      case 1:
        return CarStock(companyData, true);
      case 2:
        return Report(companyData, true);
      case 3:
        return Users(companyData, true);
      case 4:
        return Permissions(companyData, true);
      case 5:
        return BackSettings(companyData);
      default:
        return Container();
    }
  }

  checkUserSession() async {
    try {
      userParams =
          UserParams.fromJson(await SessionManager().get("M+Delivery"));
    } catch (e) {
      e.toString();
    }
    selectedCompany = userParams.selectedCompanyIndex;
    if (userParams.companyDataList.isEmpty) {
      if (mounted) Navigator.pushNamed(context, '/login');
    } else {
      bool isTokenExpired = JwtDecoder.isExpired(
          userParams.companyDataList[selectedCompany].userToken);
      if (isTokenExpired) {
        await SessionManager().destroy();
        if (mounted) Navigator.pushNamed(context, '/login');
      } else {
        companyData = userParams.companyDataList[selectedCompany];
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    checkUserSession();
  }

  @override
  Widget build(BuildContext context) {
    //   checkUserSession();
    return Scaffold(
      body: !isLoading
          ? Row(
              children: [
                Container(
                  constraints:
                      const BoxConstraints(minWidth: 250, minHeight: 800),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(125),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  margin:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 50),
                        child: Column(
                            children: userParams
                                        .companyDataList[
                                            userParams.selectedCompanyIndex]
                                        .userRoll ==
                                    0
                                ? NavigationItems.values
                                    .map(
                                      (e) => NavigationButton(
                                        onPressed: () {
                                          setState(() {
                                            activeTab = e.index;
                                          });
                                        },
                                        icon: e.icon,
                                        isActive: e.index == activeTab,
                                        title: e.title,
                                        isVisible: true,
                                      ),
                                    )
                                    .toList()
                                : NavigationItemsLogistics.values
                                    .map(
                                      (e) => NavigationButton(
                                        onPressed: () {
                                          setState(() {
                                            activeTab = e.index;
                                          });
                                        },
                                        icon: e.icon,
                                        isActive: e.index == activeTab,
                                        title: e.title,
                                        isVisible: true,
                                      ),
                                    )
                                    .toList()),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10.0, bottom: 20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 100,
                          child: TopAppBar(companyData),
                        ),
                        Expanded(child: pages()),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: Widgets().setLoading('Yenilənilir...'),
            ),
    );
  }
}
