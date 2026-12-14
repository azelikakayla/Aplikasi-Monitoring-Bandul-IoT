import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'firebase_options.dart';
import 'wifi_settings_page.dart';

const green = Color(0xFF10A88A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MonitoringBandulApp());
}

class MonitoringBandulApp extends StatelessWidget {
  const MonitoringBandulApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Smart Pendulum',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          scaffoldBackgroundColor: const Color(0xFFF7F8F8),
        ),
        home: const AuthGate(),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: green)),
            );
          }
          return snapshot.hasData ? const HomePage() : const LoginPage();
        },
      );
}

// -------------------- LOGIN --------------------

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool hidePassword = true;
  bool loading = false;

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      message('Email dan password harus diisi');
      return;
    }
    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
    } on FirebaseAuthException catch (e) {
      final messages = {
        'user-not-found': 'Akun tidak ditemukan',
        'wrong-password': 'Email atau password salah',
        'invalid-credential': 'Email atau password salah',
        'invalid-email': 'Format email tidak valid',
      };
      message(messages[e.code] ?? 'Login gagal: ${e.message ?? e.code}');
    } catch (e) {
      message('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 20),
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: green,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.power_settings_new,
                        color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 14),
                  const Text('SMART PENDULUM',
                      style: TextStyle(
                          color: green,
                          fontSize: 19,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  const Text('Monitoring Bandul Fisis',
                      style: TextStyle(color: Colors.grey, fontSize: 11)),
                  const SizedBox(height: 30),
                  field('Email', email, Icons.email_outlined,
                      keyboard: TextInputType.emailAddress),
                  const SizedBox(height: 14),
                  field('Password', password, Icons.lock_outline,
                      obscure: hidePassword,
                      suffix: IconButton(
                        icon: Icon(hidePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () =>
                            setState(() => hidePassword = !hidePassword),
                      )),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: loading ? null : login,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.white,
                          elevation: 0),
                      child: loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('LOGIN',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Belum punya akun? ',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RegisterPage()),
                      ),
                      child: const Text('Buat Akun',
                          style: TextStyle(
                              color: green, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      );
}

// -------------------- REGISTER --------------------

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nama = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool loading = false;
  bool hidePassword = true;
  bool hideConfirm = true;

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> register() async {
    if ([nama, email, password, confirm].any((c) => c.text.trim().isEmpty)) {
      message('Semua data harus diisi');
      return;
    }
    if (password.text.length < 6) {
      message('Password minimal 6 karakter');
      return;
    }
    if (password.text != confirm.text) {
      message('Konfirmasi password tidak sama');
      return;
    }

    setState(() => loading = true);
    try {
      final result = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      await result.user?.updateDisplayName(nama.text.trim());
      if (!mounted) return;
      message('Akun berhasil dibuat');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      final messages = {
        'email-already-in-use': 'Email sudah digunakan',
        'invalid-email': 'Format email tidak valid',
        'weak-password': 'Password terlalu lemah',
      };
      message(messages[e.code] ?? 'Gagal membuat akun: ${e.message ?? e.code}');
    } catch (e) {
      message('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nama.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Buat Akun')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: Column(children: [
              const Icon(Icons.person_add_alt_1, size: 72, color: green),
              const SizedBox(height: 14),
              const Text('BUAT AKUN BARU',
                  style: TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold, color: green)),
              const SizedBox(height: 25),
              field('Nama', nama, Icons.person_outline),
              const SizedBox(height: 14),
              field('Email', email, Icons.email_outlined,
                  keyboard: TextInputType.emailAddress),
              const SizedBox(height: 14),
              field('Password', password, Icons.lock_outline,
                  obscure: hidePassword,
                  suffix: IconButton(
                    icon: Icon(hidePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () =>
                        setState(() => hidePassword = !hidePassword),
                  )),
              const SizedBox(height: 14),
              field('Konfirmasi Password', confirm, Icons.lock_reset,
                  obscure: hideConfirm,
                  suffix: IconButton(
                    icon: Icon(hideConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () =>
                        setState(() => hideConfirm = !hideConfirm),
                  )),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: loading ? null : register,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: green, foregroundColor: Colors.white),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('DAFTAR',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),
        ),
      );
}

// -------------------- HOME & NAVIGATION --------------------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;

  final pages = const [
    BerandaPage(),
    DataPage(),
    GrafikPage(),
    PengaturanPage(),
  ];
  final titles = const [
    'SMART PENDULUM',
    'Data Percobaan',
    'Grafik',
    'Pengaturan',
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(titles[index],
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (value) => setState(() => index = value),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.table_chart_outlined),
                selectedIcon: Icon(Icons.table_chart),
                label: 'Data'),
            NavigationDestination(
                icon: Icon(Icons.show_chart), label: 'Grafik'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Pengaturan'),
          ],
        ),
      );
}

// -------------------- BERANDA --------------------

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref('hasil_penelitian').onValue,
        builder: (context, snapshot) {
          final records = readRecords(snapshot.data?.snapshot.value);
          final latest = records.isEmpty ? <String, dynamic>{} : records.last;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: green,
                    child: Icon(Icons.cloud_done, color: Colors.white),
                  ),
                  title: const Text('SMART PENDULUM',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(snapshot.hasError
                      ? 'Gagal membaca Firebase'
                      : records.isEmpty
                          ? 'Menunggu data dari Wemos'
                          : 'Data Firebase diterima'),
                  trailing: Icon(Icons.circle,
                      size: 12,
                      color: records.isEmpty ? Colors.orange : Colors.green),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Status Sensor',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              statusCard(
                'Sensor Infrared FC-51',
                '1 sensor digunakan untuk mendeteksi ayunan bandul',
                Icons.sensors,
              ),
              const SizedBox(height: 18),
              const Text('Hasil Pengukuran',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: valueCard('Periode',
                        '${number(latest['periode']).toStringAsFixed(2)} s',
                        Icons.timer_outlined)),
                const SizedBox(width: 10),
                Expanded(
                    child: valueCard('Frekuensi',
                        '${number(latest['frekuensi']).toStringAsFixed(2)} Hz',
                        Icons.speed)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: valueCard('Jumlah Ayunan',
                        '${integer(latest['jumlah_ayunan'])}', Icons.sync)),
                const SizedBox(width: 10),
                Expanded(
                    child: valueCard('Amplitudo',
                        '${number(latest['amplitudo']).toStringAsFixed(2)}°',
                        Icons.rotate_right)),
              ]),
              const SizedBox(height: 18),
              const Text('Grafik Real-Time',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Container(
                height: 230,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15)),
                child: records.isEmpty
                    ? const Center(child: Text('Menunggu data pengukuran...'))
                    : CustomPaint(
                        painter: PendulumGraphPainter(records),
                        child: const SizedBox.expand(),
                      ),
              ),
            ],
          );
        },
      );
}

// -------------------- DATA TABLE --------------------

class DataPage extends StatelessWidget {
  const DataPage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref('hasil_penelitian').onValue,
        builder: (context, snapshot) {
          final records = readRecords(snapshot.data?.snapshot.value);
          if (snapshot.hasError) {
            return const Center(child: Text('Gagal membaca data Firebase'));
          }
          if (records.isEmpty) {
            return const Center(child: Text('Belum ada data percobaan'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            scrollDirection: Axis.vertical,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Data Hasil Percobaan',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('No')),
                        DataColumn(label: Text('Panjang Tali')),
                        DataColumn(label: Text('Sudut')),
                        DataColumn(label: Text('Periode')),
                        DataColumn(label: Text('Frekuensi')),
                        DataColumn(label: Text('Ayunan')),
                        DataColumn(label: Text('Amplitudo')),
                      ],
                      rows: List.generate(records.length, (i) {
                        final d = records[i];
                        return DataRow(cells: [
                          DataCell(Text('${i + 1}')),
                          DataCell(Text('${d['panjang_tali'] ?? 0} cm')),
                          DataCell(Text('${d['sudut'] ?? 0}°')),
                          DataCell(Text(
                              '${number(d['periode']).toStringAsFixed(2)} s')),
                          DataCell(Text(
                              '${number(d['frekuensi']).toStringAsFixed(2)} Hz')),
                          DataCell(Text('${d['jumlah_ayunan'] ?? 0}')),
                          DataCell(Text(
                              '${number(d['amplitudo']).toStringAsFixed(2)}°')),
                        ]);
                      }),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

// -------------------- GRAFIK --------------------

class GrafikPage extends StatelessWidget {
  const GrafikPage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref('hasil_penelitian').onValue,
        builder: (context, snapshot) {
          final records = readRecords(snapshot.data?.snapshot.value);
          if (records.isEmpty) {
            return const Center(child: Text('Belum ada data untuk grafik'));
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Grafik Panjang Tali terhadap Periode',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15)),
                    child: CustomPaint(
                      painter: PendulumGraphPainter(records),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

// -------------------- PENGATURAN --------------------

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
                backgroundColor: green,
                child: Icon(Icons.person, color: Colors.white)),
            title: Text(user?.displayName ?? 'Pengguna',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(user?.email ?? '-'),
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
                backgroundColor: green,
                child: Icon(Icons.wifi, color: Colors.white)),
            title: const Text('Pengaturan WiFi',
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Atur nama dan password WiFi Wemos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const WifiSettingsPage()),
            ),
          ),
        ),
        Card(
          child: const Column(children: [
            ListTile(
              leading: Icon(Icons.cloud_done, color: Colors.green),
              title: Text('Firebase'),
              subtitle: Text('Status koneksi Firebase'),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.sensors, color: green),
              title: Text('Sensor Infrared FC-51'),
              subtitle: Text('Satu sensor digunakan pada alat'),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('LOGOUT'),
            style: ElevatedButton.styleFrom(
                backgroundColor: green, foregroundColor: Colors.white),
          ),
        ),
      ],
    );
  }
}

// -------------------- WIDGET BANTUAN --------------------

// -------------------- WIDGET BANTUAN --------------------

// Mengubah nilai Firebase menjadi double dengan aman.
double number(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

// Mengubah nilai Firebase menjadi integer dengan aman.
int integer(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

// Widget input yang digunakan pada halaman login dan registrasi.
Widget field(
  String label,
  TextEditingController controller,
  IconData icon, {
  TextInputType keyboard = TextInputType.text,
  bool obscure = false,
  Widget? suffix,
}) {
  return TextField(
    controller: controller,
    keyboardType: keyboard,
    obscureText: obscure,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: green),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF7F8F8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    ),
  );
}

// Kartu informasi status sensor.
Widget statusCard(String title, String description, IconData icon) {
  return Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: green.withValues(alpha: 0.12),
        child: Icon(icon, color: green),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(description),
    ),
  );
}

// Kartu nilai hasil pengukuran.
Widget valueCard(String title, String value, IconData icon) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: green, size: 22),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );
}

List<Map<String, dynamic>> readRecords(dynamic value) {
  final List<Map<String, dynamic>> records = [];

  void collect(dynamic node) {
    if (node is! Map) return;

    final map = Map<String, dynamic>.from(node);

    // Mengenali satu hasil perulangan dari Wemos
    if (map.containsKey('rata_rata_periode_s')) {
      final periode = number(map['rata_rata_periode_s']);
      final sudut = number(map['sudut_derajat']);

      records.add({
        ...map,
        'periode': periode,
        'frekuensi': periode > 0 ? 1 / periode : 0,
        'jumlah_ayunan': integer(map['jumlah_data']),
        'panjang_tali': number(map['panjang_cm']),
        'amplitudo': sudut,
        'sudut': sudut,
      });

      return;
    }

    // Membaca folder variasi dan perulangan
    final keys = map.keys.toList()
      ..sort();

    for (final key in keys) {
      collect(map[key]);
    }
  }

  collect(value);
  return records;
}

// -------------------- GRAFIK PANJANG TALI vs PERIODE --------------------

class PendulumGraphPainter extends CustomPainter {
  final List<Map<String, dynamic>> records;
  PendulumGraphPainter(this.records);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0, bottom = 30.0, top = 12.0, right = 10.0;
    final axis = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(left, top), Offset(left, size.height - bottom), axis);
    canvas.drawLine(Offset(left, size.height - bottom),
        Offset(size.width - right, size.height - bottom), axis);

    final points = records
        .map((d) => Offset(number(d['panjang_tali']), number(d['periode'])))
        .where((p) => p.dx >= 0 && p.dy >= 0)
        .toList();
    if (points.isEmpty) return;

    final maxX = points.map((p) => p.dx).reduce((a, b) => a > b ? a : b);
    final maxY = points.map((p) => p.dy).reduce((a, b) => a > b ? a : b);
    if (maxX == 0 || maxY == 0) return;

    final plotW = size.width - left - right;
    final plotH = size.height - top - bottom;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = left + points[i].dx / maxX * plotW;
      final y = size.height - bottom - points[i].dy / maxY * plotH;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.5,
          Paint()..color = green);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = green
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant PendulumGraphPainter oldDelegate) => true;
}
