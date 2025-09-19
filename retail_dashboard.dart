import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class RetailDashboard extends StatefulWidget {
  final int retailId;
  const RetailDashboard({super.key, required this.retailId});

  @override
  State<RetailDashboard> createState() => _RetailDashboardState();
}

class _RetailDashboardState extends State<RetailDashboard> {
  final TextEditingController productCtrl = TextEditingController();
  String status = "";

  Future<void> _listProduct() async {
    try {
      final res = await Api.retailList(widget.retailId, productCtrl.text);
      setState(() => status = res["message"]);
    } catch (e) {
      setState(() => status = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Retail Dashboard"),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (route) => false,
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
            onPressed: _listProduct,
            child: const Text("List Product"),
          ),
          if (status.isNotEmpty) Text(status),
        ],
      ),
    );
  }
}
