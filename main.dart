import 'dart:io';
import 'package:flutter/material.dart';

Future<String> getLocalIp() async {
  final interfaces = await NetworkInterface.list(
    includeLoopback: false,
    type: InternetAddressType.IPv4,
  );

  for (var interface in interfaces) {
    for (var addr in interface.addresses) {
      if (addr.address.startsWith("192.168.") ||
          addr.address.startsWith("10.") ||
          addr.address.startsWith("172.")) {
        return addr.address;
      }
    }
  }

  return "0.0.0.0";
}

void main() {
  runApp(const ClientApp());
}

class ClientApp extends StatelessWidget {
  const ClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ClientScreen(),
    );
  }
}

class ClientScreen extends StatefulWidget {
  const ClientScreen({super.key});

  @override
  State<ClientScreen> createState() => _ClientScreenState();
}

class _ClientScreenState extends State<ClientScreen> {
  WebSocket? ws;
  final logs = <String>[];

  final TextEditingController serverIpController = TextEditingController();
  final TextEditingController msgController = TextEditingController();

  bool connected = false;
  String localIp = "0.0.0.0";

  final int serverPort = 8080;

  @override
  void initState() {
    super.initState();
    setupClient();
  }

  Future<void> setupClient() async {
    // پیدا کردن آی‌پی گوشی
    localIp = await getLocalIp();

    // برای کلاینت، آی‌پی سرور = آی‌پی گوشی سرور
    serverIpController.text = localIp;
    setState(() {});

    // تلاش برای اتصال خودکار
    if (localIp != "0.0.0.0") {
      await Future.delayed(const Duration(milliseconds: 300));
      connectToServer();
    }
  }

  Future<void> connectToServer() async {
    final serverIp = serverIpController.text.trim();

    try {
      ws = await WebSocket.connect("ws://$serverIp:$serverPort");
      connected = true;

      logs.add("✔ اتصال برقرار شد: ws://$serverIp:$serverPort");
      setState(() {});

      ws!.listen((msg) {
        logs.add("📥 پیام از سرور: $msg");
        setState(() {});
      }, onDone: () {
        logs.add("⚠️ اتصال قطع شد");
        connected = false;
        setState(() {});
      });
    } catch (e) {
      logs.add("❌ خطا در اتصال: $e");
      connected = false;
      setState(() {});
    }
  }

  Future<void> disconnect() async {
    await ws?.close();
    connected = false;
    logs.add("❌ ارتباط بسته شد");
    setState(() {});
  }

  void sendMessage() {
    final msg = msgController.text.trim();
    if (msg.isEmpty || ws == null) return;

    ws!.add(msg);
    logs.add("📤 پیام کلاینت: $msg");
    msgController.clear();
    setState(() {});
  }

  @override
  void dispose() {
    ws?.close();
    msgController.dispose();
    serverIpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleIp = "CLIENT — $localIp";

    return Scaffold(
      appBar: AppBar(title: Text(titleIp)),
      body: Column(
        children: [
          const SizedBox(height: 10),

          // فقط نمایش IP، غیرقابل ویرایش
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: serverIpController,
              readOnly: true,
              enabled: false,
              decoration: const InputDecoration(
                labelText: "IP سرور (خودکار)",
                border: OutlineInputBorder(),
              ),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: connected ? null : connectToServer,
                child: const Text("Reconnect"),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: connected ? disconnect : null,
                child: const Text("Disconnect"),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: msgController,
                    decoration: const InputDecoration(
                      hintText: "پیام کلاینت...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: connected ? sendMessage : null,
                  child: const Text("ارسال"),
                ),
              ],
            ),
          ),

          Expanded(
            child: Container(
              color: Colors.black,
              child: ListView(
                children: logs
                    .map((e) =>
                    Text(e, style: const TextStyle(color: Colors.lightBlueAccent)))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
