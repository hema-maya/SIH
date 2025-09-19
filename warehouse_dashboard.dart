import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class WarehouseDashboard extends StatefulWidget {
  final int warehouseId;
  const WarehouseDashboard({super.key, required this.warehouseId});

  @override
  State<WarehouseDashboard> createState() => _WarehouseDashboardState();
}

class _WarehouseDashboardState extends State<WarehouseDashboard> {
  String status = "";

  Future<void> _storeHerb() async {
    try {
      final res = await Api.warehouseStore(widget.warehouseId);
      setState(() => status = res["message"]);
    } catch (e) {
      setState(() => status = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Warehouse Dashboard"),
        backgroundColor: Colors.brown,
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
          ElevatedButton(
            onPressed: _storeHerb,
            child: const Text("Store Herb"),
          ),
          if (status.isNotEmpty) Text(status),
        ],
      ),
    );
  }
}
