import 'package:material_ui/material_ui.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:mplusdelivery/pages/delivery/deliveredpoints.dart';
import 'package:mplusdelivery/pages/delivery/locations.dart';
import 'package:mplusdelivery/theme/styles.dart';
import '../../model/userparams.dart';
import '../../widgets/widgets.dart';
import '../topappbar.dart';
import 'home.dart';

class Delivery extends StatefulWidget {
  const Delivery({super.key});

  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState extends State<Delivery> {
  late UserParams userParams =
      UserParams(companyDataList: [], selectedCompanyIndex: 0);
  int currentPageIndex = 0;
  int selectedCompany = 0;
  bool isLoading = true;
  CompanyData companyData = CompanyData(
      userToken: '',
      userUID: '',
      userFullName: '',
      userRoll: 0,
      userCompanyName: '',
      serverName: '');

  checkUserSession() async {
    try {
      userParams =
          UserParams.fromJson(await SessionManager().get("M+Delivery"));
    } catch (e) {
      e.toString();
    }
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
    super.initState();
    checkUserSession();
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? Scaffold(
            appBar: AppBar(
              leading: TopAppBar(companyData),
              leadingWidth: double.infinity,
            ),
            bottomNavigationBar: BottomNavigationBar(
              selectedItemColor: Styles.defaultWidgetForeColor,
              currentIndex: currentPageIndex,
              onTap: (index) {
                setState(() {
                  currentPageIndex = index;
                });
              },
              items: const <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Ana səhifə',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.location_on_rounded),
                  label: 'Sifarişlər',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.location_off_sharp),
                  label: 'Çatdırılmışlar',
                ),
              ],
            ),
            body: <Widget>[
              Home(companyData),
              Locations(companyData),
              DeliveredPoints(companyData),
            ][currentPageIndex])
        : Widgets().setLoading('Yenilənilir...');
  }
}
