import 'dart:io';

Future<void> main() async {
  final clientIp = "192.168.1.20";
  final clientPort = 8081;

  final server = await HttpServer.bind(clientIp, clientPort);
  print("✔ سرور کلاینت اجرا شد: http://$clientIp:$clientPort/");

  await for (HttpRequest req in server) {
    final msg = req.uri.queryParameters['msg'];
    if (msg != null && msg.isNotEmpty) {
      print("📥 پیام از سرور دریافت شد: $msg");
      req.response.write("پیام کلاینت دریافت شد: $msg");
    } else {
      req.response.write("سرور کلاینت فعال است");
    }

    await req.response.close();
  }
}
