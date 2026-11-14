import 'package:limlit_new/core/network/api_client.dart';

String getCleanErrorMessage(dynamic e) {
  String message = '';
  if (e is ApiException) {
    message = e.message;
  } else if (e is UserAlreadyExistsException) {
    message = e.message;
  } else {
    message = e.toString();
  }

  final urlRegex = RegExp(r'https?://[^\s]+');
  message = message.replaceAll(urlRegex, '').trim();

  if (message.contains('SocketException') ||
      message.contains('Failed host lookup') || 
      message.contains('NetworkIsUnreachable') ||
      message.contains('Connection refused') ||
      message.contains('connection timed out') ||
      message.contains('No address associated with hostname')) {
    return 'Connection error. Please check your internet connection.';
  }

  final apiExceptionRegex = RegExp(r'^ApiException\(\d+\):\s*');
  message = message.replaceFirst(apiExceptionRegex, '');

  if (message.startsWith('Exception: ')) {
    message = message.substring(11);
  }
  if (message.startsWith('ClientException: ')) {
    message = message.substring(17);
  }
  return message;
}
