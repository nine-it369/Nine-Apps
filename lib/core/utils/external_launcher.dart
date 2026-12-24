import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] outside the app and shows [failure] when nothing can handle it.
Future<void> openExternally(BuildContext context, Uri uri, {required String failure}) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Exception {
    opened = false;
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(failure)));
}
