import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class LabDashboard extends StatefulWidget {
  final int labId;
  const LabDashboard({super.key, required this.labId});

  @override
  State<LabDashboard> createState() => _LabDashboardState();
}

class _LabDashboardState extends State<LabDashboard> {
  String result = "";

  Future<void> _verifyHerb(String outcome) async {
    try {
      final res = await Api.labVerify(widget.labId, outcome);
      setState(() => result = res["message"]);
    } catch (e) {
      setState(() => result = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lab Dashboard"),
        backgroundColor: Colors.orange,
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
            onPressed: () => _verifyHerb("Passed"),
            child: const Text("Mark Herb as Passed"),
          ),
          ElevatedButton(
            onPressed: () => _verifyHerb("Failed"),
            child: const Text("Mark Herb as Failed"),
          ),
          if (result.isNotEmpty)
            Text(result, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
