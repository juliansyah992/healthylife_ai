// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

Future<bool> requestWebNotificationPermission() async {
  try {
    if (!html.Notification.supported) return false;
    if (html.Notification.permission == 'granted') return true;
    if (html.Notification.permission == 'denied') return false;
    final permission = await html.Notification.requestPermission();
    return permission == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool> showWebNotification({
  required String title,
  required String body,
}) async {
  try {
    if (!html.Notification.supported) return false;
    if (html.Notification.permission != 'granted') {
      final granted = await requestWebNotificationPermission();
      if (!granted) return false;
    }
    html.Notification(
      title,
      body: body,
      icon: 'icons/Icon-192.png',
    );
    return true;
  } catch (_) {
    return false;
  }
}
