import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a web address in the browser, or in its own app (Meet, Zoom).
Future<void> openLink(String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } on Exception {
    // No app for this link: same message as below
  }
  showToast('Could not open the link.', kind: ToastKind.error);
}

/// Opens a SAHAYAK page this app does not have on the website, e.g. '/help-requests'.
Future<void> openWebsite(String path) =>
    openLink(Uri.parse(kApiBaseUrl).resolve(path).toString());
