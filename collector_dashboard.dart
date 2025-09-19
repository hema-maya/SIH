import 'package:flutter/material.dart';
import '../services/api.dart';
import 'auth_screen.dart';

class CollectorDashboard extends StatefulWidget {
  final int collectorId;
  const CollectorDashboard({super.key, required this.collectorId});

  @override
  State<CollectorDashboard> createState() => _CollectorDashboardState();
}

class _CollectorDashboardState extends State<CollectorDashboard> {
  List<dynamic> uploads = [];
  bool isLoading = false;

  Future<void> _loadRequests() async {
    setState(() => isLoading = true);
    try {
      final res = await Api.getCollectorRequests();
      setState(() => uploads = res);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Collector Dashboard"),
        backgroundColor: Colors.blue,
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
            onPressed: _loadRequests,
            child: const Text("Load Farmer Uploads"),
          ),
          if (isLoading) const CircularProgressIndicator(),
          Expanded(
            child: ListView.builder(
              itemCount: uploads.length,
              itemBuilder: (ctx, i) {
                final u = uploads[i];
                return ListTile(
                  title: Text(u["label"] ?? "Unknown"),
                  subtitle: Text(
                    "Confidence: ${(u["confidence"] * 100).toStringAsFixed(2)}%",
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
