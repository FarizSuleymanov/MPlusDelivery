import 'package:flutter/widgets.dart';
import '../core/api_exception.dart';
import 'returnmessages.dart';

/// Shows [error] as a red snackbar. A 401 is silent: the core layer already ends the session
/// and navigates to the login page. Does nothing if [context] is no longer mounted.
void reportError(BuildContext context, Object error) {
  if (error is ApiException) {
    if (error.kind == ApiErrorKind.unauthorized) return;
    if (context.mounted) ReturnMessages(context).showSnackBar(error.message, 0);
    return;
  }
  debugPrint('Unexpected error: $error');
  if (context.mounted) ReturnMessages(context).showSnackBar('Xəta baş verdi!', 0);
}
