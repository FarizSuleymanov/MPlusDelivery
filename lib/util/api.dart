import 'dart:convert';
import 'dart:io';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:http/http.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/util/returnmessages.dart';

class API {
  Future getAuthorization_(String url_, Map bodydata) async {
    Uri url = Uri.parse(url_);
    var body = json.encode(bodydata);
    Response response = Response("{}", 999);
    try {
      response = await post(url,
          headers: {"Content-Type": "application/json"}, body: body);
    } catch (e) {
      response;
    }
    return response;
  }

  Future<Response> post_(
      BuildContext context, String url_, Map bodydata, String token) async {
    Uri url = Uri.parse(url_);
    var body = json.encode(bodydata);
    Response response = Response("{}", 999);
    try {
      response = await post(url,
          headers: {
            "Content-Type": "application/json",
            HttpHeaders.authorizationHeader: 'Bearer $token'
          },
          body: body);
    } catch (e) {
      response;
    }
    if (response.statusCode == 401) {
      await SessionManager().destroy();
      if (context.mounted) Navigator.pushNamed(context, '/login');
    } else if (response.statusCode == 403) {
      if (context.mounted) {
        ReturnMessages(context).showSnackBar(
             'Bu əməliyyat üçün səlahiyyətiniz yoxdur!', 0);
      }
    } else if (response.statusCode == 409) {
      if (context.mounted) {
        ReturnMessages(context).showSnackBar( response.body.toString(), 0);
      }
    } else if (response.statusCode != 200) {
      if (context.mounted) {
        ReturnMessages(context).showSnackBar( 'Xəta yarandı!', 0);
      }
    }
    return response;
  }

  Future<Response> getImage_(String url_, String token) async {
    Uri url = Uri.parse(url_);
    Response response = Response("{}", 999);
    try {
      response = await get(
        url,
        headers: {
          "Content-Type": "application/json",
          HttpHeaders.authorizationHeader: 'Bearer $token'
        },
      );
    } catch (e) {
      response;
    }
    return response;
  }
}
