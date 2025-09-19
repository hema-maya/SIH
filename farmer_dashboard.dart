import 'dart:typed_data';
import 'dart:io' show File, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'auth_screen.dart';

class FarmerDashboard extends StatefulWidget {
  final int farmerId; // farmer ID from signup/login

  const FarmerDashboard({required this.farmerId, super.key});

  @override
  State<FarmerDashboard> createState() => _FarmerDashboardState();
}

class _FarmerDashboardState extends State<FarmerDashboard> {
  Uint8List? _selectedImage;
  bool isLoading = false;
  String resultMessage = "";
  int creditScore = 50;

  /// Pick image (cross-platform: Web + Android + iOS)
  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null) return;

    Uint8List? fileBytes;

    if (result.files.first.bytes != null) {
      // Web
      fileBytes = result.files.first.bytes;
    } else if (result.files.first.path != null) {
      // Mobile/Desktop
      fileBytes = await File(result.files.first.path!).readAsBytes();
    }

    if (fileBytes == null) {
      setState(() => resultMessage = "❌ Could not read file");
      return;
    }

    setState(() {
      _selectedImage = fileBytes;
      resultMessage = "";
    });

    await _uploadToBackend(fileBytes, result.files.first.name);
  }

  /// Upload image to backend Flask API
  Future<void> _uploadToBackend(Uint8List fileBytes, String fileName) async {
    setState(() => isLoading = true);

    // Dynamically pick the correct base URL
    final baseUrl = kIsWeb
        ? "http://127.0.0.1:3000" // Web runs on same machine
        : (Platform.isAndroid
              ? "http://10.0.2.2:3000" // Android Emulator
              : "http://127.0.0.1:3000"); // iOS simulator/desktop

    try {
      var request = http.MultipartRequest("POST", Uri.parse("$baseUrl/verify"));

      request.fields["user_id"] = widget.farmerId.toString();
      request.files.add(
        http.MultipartFile.fromBytes("file", fileBytes, filename: fileName),
      );

      var response = await request.send();

      if (response.statusCode == 200) {
        var respStr = await response.stream.bytesToString();
        var data = jsonDecode(respStr);

        setState(() {
          if (data["status"] == "success") {
            resultMessage =
                "✅ Verified: ${data['label']} (Conf: ${(data['confidence'] * 100).toStringAsFixed(2)}%)\nHash: ${data['hash']}";
            creditScore += 10;
          } else {
            resultMessage =
                "❌ Low Confidence (${(data['confidence'] * 100).toStringAsFixed(2)}%) – Not Stored";
            creditScore -= 5;
          }
        });
      } else {
        setState(() {
          resultMessage = "❌ Duplicate Image  (${response.statusCode})";
          creditScore -= 5;
        });
      }
    } catch (e) {
      setState(() {
        resultMessage = "❌ Error: $e";
      });
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Farmer Dashboard"),
        backgroundColor: Colors.green.shade400,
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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (_selectedImage != null)
              Image.memory(_selectedImage!, height: 200),
            const SizedBox(height: 20),

            Text(
              "Credit Score: $creditScore",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.upload_file),
              label: const Text("Upload Herb Image"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade300,
              ),
            ),

            const SizedBox(height: 20),
            if (isLoading) const CircularProgressIndicator(),
            if (resultMessage.isNotEmpty)
              Text(
                resultMessage,
                style: TextStyle(
                  fontSize: 16,
                  color: resultMessage.contains("✅")
                      ? Colors.green
                      : Colors.red,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
