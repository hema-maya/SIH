import 'package:flutter/material.dart';
import 'farmer_dashboard.dart';
import 'collector_dashboard.dart';
import 'lab_dashboard.dart';
import 'warehouse_dashboard.dart';
import 'manufacturer_dashboard.dart';
import 'retail_dashboard.dart';
import 'consumer_dashboard.dart';
import '../services/api.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  final _username = TextEditingController();
  final _password = TextEditingController();
  String role = "Farmer";
  bool loading = false;

  final roles = [
    "Farmer",
    "Collector",
    "Manufacturer",
    "Lab",
    "Warehouse",
    "Retail",
    "Consumer",
  ];

  void _switchMode() => setState(() => isLogin = !isLogin);

  Future<void> _submit() async {
    final username = _username.text.trim();
    final password = _password.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _show("Please enter username and password");
      return;
    }

    setState(() => loading = true);

    try {
      if (isLogin) {
        final res = await Api.login(username, password);

        if (res["status"] == "success") {
          final userId = res["user_id"];
          final userRole = res["role"];

          if (!mounted) return;

          // 🚀 Navigate based on role
          switch (userRole) {
            case "Farmer":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => FarmerDashboard(
                    farmerId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            case "Collector":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => CollectorDashboard(
                    collectorId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            case "Lab":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      LabDashboard(labId: int.tryParse(userId.toString()) ?? 0),
                ),
              );
              break;

            case "Warehouse":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => WarehouseDashboard(
                    warehouseId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            case "Manufacturer":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => ManufacturerDashboard(
                    manufacturerId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            case "Retail":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => RetailDashboard(
                    retailId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            case "Consumer":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => ConsumerDashboard(
                    consumerId: int.tryParse(userId.toString()) ?? 0,
                  ),
                ),
              );
              break;

            default:
              _show("Unknown role: $userRole");
          }
        } else {
          _show(res["message"] ?? "Login failed");
        }
      } else {
        final res = await Api.signup(username, password, role);
        if (res["status"] == "success") {
          _show("Signup successful. Please login.");
          setState(() => isLogin = true);
        } else {
          _show(res["message"] ?? "Signup failed");
        }
      }
    } catch (e) {
      _show("Error: $e");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    const babyGreen = Color(0xFFBFEBC7);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(18),
            width: 420,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FlutterLogo(size: 72),
                const SizedBox(height: 12),
                Text(
                  isLogin ? "Welcome Back" : "Create Account",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _username,
                  decoration: const InputDecoration(labelText: "Username"),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: "Password"),
                ),
                const SizedBox(height: 8),
                if (!isLogin)
                  DropdownButtonFormField<String>(
                    value: role,
                    items: roles
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) => setState(() => role = v ?? role),
                    decoration: const InputDecoration(labelText: "Role"),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : _submit,
                    style: ElevatedButton.styleFrom(backgroundColor: babyGreen),
                    child: loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isLogin ? "Login" : "Sign up"),
                  ),
                ),
                TextButton(
                  onPressed: _switchMode,
                  child: Text(
                    isLogin ? "Create account" : "Already have account? Login",
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
