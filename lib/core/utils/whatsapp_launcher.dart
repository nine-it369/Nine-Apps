import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return _open(
      context,
      Uri.https('wa.me', '/$number', {'text': ?message}),
      'WhatsApp tidak dapat dibuka. Hubungi +$number.',
    );
  }

  static Future<void> callCare(BuildContext context) => call(context, '+$careNumber');

  static Future<void> call(BuildContext context, String phone) => _open(
        context,
        Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')),
        'Panggilan tidak dapat dibuka. Hubungi $phone.',
      );

  static Future<void> _open(BuildContext context, Uri uri, String failure) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(failure)));
  }
}
