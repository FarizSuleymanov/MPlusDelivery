import 'package:material_ui/material_ui.dart';

class ReturnMessages{
  BuildContext context;
  ReturnMessages(this.context);

  showSnackBar( String text, int status) {
    return ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          backgroundColor: status == 0 ? Colors.red : Colors.green,
          content: Center(
              child: Text(
            text,
            style: const TextStyle(fontSize: 20),
          ))),
    );
  }

  Future<void> showErrorDialog(String message) async {
    if (!context.mounted) return;

    String header = 'Xəta baş verdi';
    String done = 'OK';

    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color bgColor = isDark ? Colors.grey[850]! : Colors.white;
    Color textColor = isDark ? Colors.white : Colors.black;
    message = message.replaceAll('Exception:', ' ');

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          canPop: false,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.only(top: 100),
              child: Stack(
                alignment: Alignment.topCenter,
                children: <Widget>[
                  Container(
                    width: 250,
                    margin: const EdgeInsets.only(top: 40),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.only(
                      top: 30,
                      left: 20,
                      right: 20,
                      bottom: 20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Center(
                          child: Text(
                            header,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontFamily: 'poppins_semibold',
                              color: textColor,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: textColor),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: Text(
                                done,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    maxRadius: 35,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      maxRadius: 30,
                      backgroundColor: Colors.red,
                      child: Icon(
                        Icons.error_outline_sharp,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
