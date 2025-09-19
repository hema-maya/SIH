import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class ManufacturerDashboard extends StatefulWidget {
  final int manufacturerId;
  const ManufacturerDashboard({super.key, required this.manufacturerId});

  @override
  State<ManufacturerDashboard> createState() => _ManufacturerDashboardState();
}

class _ManufacturerDashboardState extends State<ManufacturerDashboard> {
  String status = "";

  Future<void> _useHerb() async {
    try {
      final res = await Api.manufacturerUse(widget.manufacturerId);
      setState(() => status = res["message"]);
    } catch (e) {
      setState(() => status = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manufacturer Dashboard"),
        backgroundColor: Colors.purple,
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
          ElevatedButton(
            onPressed: _useHerb,
            child: const Text("Use Herb for Production"),
          ),
          if (status.isNotEmpty) Text(status),
        ],
      ),
    );
  }
}
