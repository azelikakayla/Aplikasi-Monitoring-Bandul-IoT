
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class WifiSettingsPage extends StatefulWidget {
  const WifiSettingsPage({super.key});

  @override
  State<WifiSettingsPage> createState() => _WifiSettingsPageState();
}

class _WifiSettingsPageState extends State<WifiSettingsPage> {
  final storage = const FlutterSecureStorage();

  final ssidController = TextEditingController();
  final passwordController = TextEditingController();

  bool showPassword = false;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadWifi();
  }

  Future<void> loadWifi() async {
    final ssid = await storage.read(key: 'wifi_ssid');
    final password = await storage.read(key: 'wifi_password');

    if (!mounted) return;

    ssidController.text = ssid ?? '';
    passwordController.text = password ?? '';
  }

  Future<void> saveWifi() async {
    final ssid = ssidController.text.trim();
    final password = passwordController.text;

    if (ssid.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama dan password WiFi harus diisi'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await storage.write(key: 'wifi_ssid', value: ssid);
      await storage.write(key: 'wifi_password', value: password);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan WiFi berhasil disimpan'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  void dispose() {
    ssidController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF102D50);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Pengaturan WiFi'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(Icons.wifi, size: 75, color: navy),
            ),
            const SizedBox(height: 15),
            const Center(
              child: Text(
                'Koneksi Wemos D1 R32',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Masukkan jaringan WiFi yang akan digunakan oleh alat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 30),

            const Text('Nama WiFi (SSID)',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: ssidController,
              decoration: InputDecoration(
                hintText: 'Masukkan nama WiFi',
                prefixIcon: const Icon(Icons.wifi),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 20),

            const Text('Password WiFi',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: passwordController,
              obscureText: !showPassword,
              decoration: InputDecoration(
                hintText: 'Masukkan password WiFi',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(showPassword
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () {
                    setState(() => showPassword = !showPassword);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : saveWifi,
                icon: const Icon(Icons.save),
                label: Text(isSaving
                    ? 'Menyimpan...'
                    : 'Simpan Pengaturan WiFi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Informasi: Data WiFi akan disimpan secara aman '
              'di perangkat HP. Pengiriman konfigurasi ke Wemos '
              'akan dibuat pada tahap berikutnya.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

