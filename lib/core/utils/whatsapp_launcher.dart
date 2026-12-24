import 'package:flutter/material.dart';
import 'external_launcher.dart';

/// Opens WhatsApp chats and phone calls outside the app.
class WhatsappLauncher {
  WhatsappLauncher._();

  /// Nine customer care, the same number as the garage website.
  static const careNumber = '62895622655759';
  static const careNumberLabel = '+62 895-6226-55759';

  static Future<void> openCare(BuildContext context, {required String message}) =>
      openChat(context, phone: careNumber, message: message);

  static Future<void> openChat(
    BuildContext context, {
    required String phone,
    String? message,
  }) {
    final number = phone.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0'), '62');
    return openExternally(
      context,
      // Percent-encoded: WhatsApp on iOS shows a "+" for spaces otherwise.
      Uri.parse(
        'https://wa.me/$number${message == null ? '' : '?text=${Uri.encodeComponent(message)}'}',
      ),
      failure: 'WhatsApp tidak dapat dibuka. Hubungi +$number.',
    );
  }

  static Future<void> callCare(BuildContext context) => call(context, '+$careNumber');

  static Future<void> call(BuildContext context, String phone) => openExternally(
        context,
        Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')),
        failure: 'Panggilan tidak dapat dibuka. Hubungi $phone.',
      );
}
