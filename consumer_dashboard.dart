import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class ConsumerDashboard extends StatefulWidget {
  final int consumerId;
  const ConsumerDashboard({super.key, required this.consumerId});

  @override
  State<ConsumerDashboard> createState() => _ConsumerDashboardState();
}

class _ConsumerDashboardState extends State<ConsumerDashboard> {
  final TextEditingController productCtrl = TextEditingController();
  String status = "";

  Future<void> _buyProduct() async {
    try {
      final res = await Api.consumerBuy(widget.consumerId, productCtrl.text);
      setState(() => status = res["message"]);
    } catch (e) {
      setState(() => status = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Consumer Dashboard"),
        backgroundColor: Colors.red,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (route) =>
                    false, // clear stack so back button won’t go to dashboard again
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          TextField(
            controller: productCtrl,
            decoration: const InputDecoration(labelText: "Product name"),
          ),
          ElevatedButton(
            onPressed: _buyProduct,
            child: const Text("Buy Product"),
          ),
          if (status.isNotEmpty) Text(status),
        ],
      ),
    );
  }
}
