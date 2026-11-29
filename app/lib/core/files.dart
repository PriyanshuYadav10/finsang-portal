import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/common.dart';
import 'api.dart';
import 'store.dart';

/// Files on the portal need the login session, so they are downloaded with the app's session and then opened.
Future<void> openPortalFile(BuildContext context, AppStore st, String fileId, String name) async {
  toast(context, 'Downloading…');
  try {
    final res = await st.api.getBytes('/api/files/$fileId');
    final dir = await getTemporaryDirectory();
    final safe = name.replaceAll(RegExp(r'[^\w.\- ()]'), '_');
    final f = File('${dir.path}/$fileId-$safe');
    await f.writeAsBytes(res);
    final r = await OpenFilex.open(f.path);
    if (r.type != ResultType.done && context.mounted) toast(context, 'No app on this phone can open this file type.', error: true);
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message, error: true);
  } catch (_) {
    if (context.mounted) toast(context, 'Could not open the file.', error: true);
  }
}

Future<void> openLink(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, 'Could not open that link.', error: true);
}
