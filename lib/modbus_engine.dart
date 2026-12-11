
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:usb_serial_next/usb_serial_next.dart';
import 'modbus_engine.dart';

const navy = Color(0xFF073B83);
const blue = Color(0xFF1268E8);
const pale = Color(0xFFF2F6FF);
const ink = Color(0xFF14233D);

void main() => runApp(const ModbusAnalyzerApp());

class ModbusAnalyzerApp extends StatelessWidget {
  const ModbusAnalyzerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Modbus Analyzer',
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: pale,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white, centerTitle: false),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD8E2F3))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD8E2F3))), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    builder: (context, child) => Column(
      children: [
        Expanded(child: child ?? const SizedBox.shrink()),
        SafeArea(top: false, child: const MadeByFooter()),
      ],
    ),
    home: const AppShell(),
  );
}

class AppShell extends StatefulWidget { const AppShell({super.key}); @override State<AppShell> createState() => _AppShellState(); }
class _AppShellState extends State<AppShell> {
  final engine = ModbusEngine();
  int tab = 0;
  bool connected = false;
  final List<WireEvent> logs = [];
  int txCount = 0, rxCount = 0, errorCount = 0;
  int txBytes = 0, rxBytes = 0;
  StreamSubscription<WireEvent>? eventSub;
  @override void initState() { super.initState(); eventSub = engine.events.listen((e) { if (mounted) setState(() { logs.insert(0, e); if (logs.length > 200) logs.removeLast(); if (e.direction == 'TX') { txCount++; txBytes += e.bytes.length; } else if (e.direction == 'RX') { rxCount++; rxBytes += e.bytes.length; } else if (e.direction == 'ERROR') { errorCount++; } }); }); }
  @override void dispose() { eventSub?.cancel(); unawaited(engine.dispose()); super.dispose(); }
  void go(int index) => setState(() => tab = index);
  @override Widget build(BuildContext context) {
    final pages = [
      HomePage(connected: connected, onConnect: () => go(1), onPage: go, onDashboard: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DataDashboardPage())), onSettings: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage()))),
      ConnectionPage(engine: engine, onStatus: (v) => setState(() => connected = v)),
      LivePage(logs: logs, connected: connected, txCount: txCount, rxCount: rxCount, errorCount: errorCount, txBytes: txBytes, rxBytes: rxBytes),
      RegistersPage(engine: engine, connected: connected),
      ProfilesPage(onOpenDevice: (name) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DeviceMonitorPage(
          deviceName: name, engine: engine, connected: connected,
        )),
      )),
    ];
    return Scaffold(body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: go,
        destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.cable), label: 'Connect'), NavigationDestination(icon: Icon(Icons.monitor_heart_outlined), label: 'Monitor'),
          NavigationDestination(icon: Icon(Icons.table_chart_outlined), label: 'Registers'), NavigationDestination(icon: Icon(Icons.devices_other), label: 'Devices')]),
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(onPressed: () => go(1), icon: const Icon(Icons.link), label: const Text('Connect')) : null);
  }
}

class MadeByFooter extends StatelessWidget {
  const MadeByFooter({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFB8C9E3), width: 1)),
    ),
    child: const Text(
      'Developed by Engineer Asif Sial',
      textAlign: TextAlign.center,
      style: TextStyle(color: navy, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: .4),
    ),
  );
}

class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, required this.child, this.actions = const []});
  final String title; final Widget child; final List<Widget> actions;
  @override Widget build(BuildContext context) => Column(children: [Container(height: 58, color: navy, padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(children: [const Icon(Icons.bolt, color: Colors.lightBlueAccent, size: 28), const SizedBox(width: 10), Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700))), ...actions])), Expanded(child: child)]);
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.connected, required this.onConnect, required this.onPage, required this.onDashboard, required this.onSettings});
  final bool connected; final VoidCallback onConnect; final ValueChanged<int> onPage; final VoidCallback onDashboard, onSettings;
  @override Widget build(BuildContext context) => PageFrame(title: 'Modbus Analyzer', child: ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('UNIVERSAL RTU / TCP TOOL', style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontSize: 11)), const SizedBox(height: 12), const Text('Modbus Analyzer', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)), const Text('RS485 • USB OTG • Ethernet Gateway', style: TextStyle(color: Colors.white70)), const SizedBox(height: 18), Row(children: [Icon(Icons.circle, color: connected ? Colors.greenAccent : Colors.orangeAccent, size: 12), const SizedBox(width: 8), Text(connected ? 'Connected' : 'Ready to connect', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])])),
    const SizedBox(height: 18), GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.32, children: [
      HomeTile(icon: Icons.usb, title: 'USB / IP Connect', subtitle: 'Serial or Gateway', onTap: onConnect),
      HomeTile(icon: Icons.monitor_heart, title: 'Live Monitor', subtitle: 'TX / RX / Errors', onTap: () => onPage(2)),
      HomeTile(icon: Icons.table_chart, title: 'Registers', subtitle: 'Read Holding / Input', onTap: () => onPage(3)),
      HomeTile(icon: Icons.memory, title: 'Device Profiles', subtitle: 'Analyzer / Inverter', onTap: () => onPage(4)),
      HomeTile(icon: Icons.query_stats, title: 'Data Dashboard', subtitle: 'Electrical readings', onTap: onDashboard),
      HomeTile(icon: Icons.settings, title: 'Settings & Tools', subtitle: 'App and diagnostics', onTap: onSettings),
    ]), const SizedBox(height: 16), const SectionTitle('Quick information'), const InfoCard(icon: Icons.info_outline, title: 'Universal Modbus engine', text: 'Use a device register map to decode vendor-specific measurements. Generic register values can be read without a profile.'),
  ]));
}
class HomeTile extends StatelessWidget { const HomeTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap}); final IconData icon; final String title, subtitle; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Material(color: Colors.white, borderRadius: BorderRadius.circular(18), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: blue, size: 30), const SizedBox(height: 10), Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.bold)), Text(subtitle, style: const TextStyle(color: Colors.blueGrey, fontSize: 12))])))); }

class ConnectionPage extends StatefulWidget { const ConnectionPage({super.key, required this.engine, required this.onStatus}); final ModbusEngine engine; final ValueChanged<bool> onStatus; @override State<ConnectionPage> createState() => _ConnectionPageState(); }
class _ConnectionPageState extends State<ConnectionPage> {
  bool ipMode = false, busy = false; List<dynamic> devices = []; dynamic selectedDevice;
  final ip = TextEditingController(text: '192.168.0.100'), port = TextEditingController(text: '502');
  String baud = '9600', parity = 'None', protocol = 'Modbus TCP', message = 'Not connected';
  @override void initState() { super.initState(); scan(); }
  Future<void> scan() async { try { final found = await widget.engine.listUsbDevices(); if (mounted) setState(() { devices = found; selectedDevice = found.isNotEmpty ? found.first : null; }); } catch (e) { if (mounted) setState(() => message = e.toString()); } }
  Future<void> connect() async { setState(() { busy = true; message = 'Connecting...'; }); try {
    if (ipMode) { await widget.engine.connectTcp(ip.text.trim(), int.parse(port.text.trim()), rtuOverTcp: protocol == 'Modbus RTU over TCP'); }
    else { if (selectedDevice == null) throw Exception('No USB serial device found.'); await widget.engine.connectUsb(selectedDevice, baudRate: int.parse(baud), parity: parity == 'Even' ? Parity.even : parity == 'Odd' ? Parity.odd : Parity.none); }
    widget.onStatus(true); setState(() => message = 'Connected successfully');
  } catch (e) { widget.onStatus(false); setState(() => message = e.toString()); } finally { if (mounted) setState(() => busy = false); } }
  Future<void> disconnect() async { await widget.engine.disconnect(); widget.onStatus(false); setState(() => message = 'Disconnected'); }
  @override void dispose() { ip.dispose(); port.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => PageFrame(title: 'Connection Setup', child: ListView(padding: const EdgeInsets.all(16), children: [
    SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('Serial Port'), icon: Icon(Icons.usb)), ButtonSegment(value: true, label: Text('IP Address'), icon: Icon(Icons.language))], selected: {ipMode}, onSelectionChanged: (v) => setState(() => ipMode = v.first)), const SizedBox(height: 16),
    if (!ipMode) ...[const SectionTitle('USB Serial Settings'), const FieldLabel('USB Device'), DropdownButtonFormField<dynamic>(value: selectedDevice, isExpanded: true, decoration: const InputDecoration(), items: devices.map((d) => DropdownMenuItem<dynamic>(value: d, child: Text(d.toString(), overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) => setState(() => selectedDevice = v)), const SizedBox(height: 12), const FieldLabel('Baud Rate'), DropdownButtonFormField<String>(value: baud, items: ['4800','9600','19200','38400','57600','115200'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => baud = v ?? '9600')), const SizedBox(height: 12), const FieldLabel('Parity'), DropdownButtonFormField<String>(value: parity, items: ['None','Even','Odd'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => parity = v ?? 'None')), const SizedBox(height: 10), OutlinedButton.icon(onPressed: scan, icon: const Icon(Icons.refresh), label: const Text('Scan USB Devices'))]
    else ...[const SectionTitle('Network Settings'), const FieldLabel('Gateway IP Address'), TextField(controller: ip, keyboardType: TextInputType.url), const SizedBox(height: 12), const FieldLabel('Port'), TextField(controller: port, keyboardType: TextInputType.number), const SizedBox(height: 12), const FieldLabel('Protocol'), DropdownButtonFormField<String>(value: protocol, items: ['Modbus TCP','Modbus RTU over TCP'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => protocol = v ?? 'Modbus TCP')), const SizedBox(height: 8), const InfoCard(icon: Icons.info_outline, title: 'TCP mode note', text: 'Modbus TCP uses MBAP framing. RTU over TCP sends RTU frames with CRC through the TCP socket. Confirm the gateway mode and port before connecting.')],
    const SizedBox(height: 18), FilledButton.icon(onPressed: busy ? null : (widget.engine.isConnected ? disconnect : connect), icon: Icon(widget.engine.isConnected ? Icons.link_off : Icons.link), label: Text(busy ? 'Please wait...' : widget.engine.isConnected ? 'Disconnect' : 'Connect'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))), const SizedBox(height: 12), InfoCard(icon: widget.engine.isConnected ? Icons.check_circle : Icons.info_outline, title: 'Connection Status', text: message),
  ]));
}

class LivePage extends StatelessWidget {
  const LivePage({super.key, required this.logs, required this.connected, required this.txCount, required this.rxCount, required this.errorCount, required this.txBytes, required this.rxBytes});
  final List<WireEvent> logs; final bool connected;
  final int txCount, rxCount, errorCount, txBytes, rxBytes;
  @override Widget build(BuildContext context) => PageFrame(title: 'Live Monitor', child: ListView(padding: const EdgeInsets.all(16), children: [
    StatusBanner(connected: connected), const SizedBox(height: 14),
    const SectionTitle('Communication Counters'),
    Row(children: [Expanded(child: _TrafficCounter(label: 'TX Frames', value: txCount, bytes: txBytes, color: Colors.green.shade700, icon: Icons.north_east)), const SizedBox(width: 8), Expanded(child: _TrafficCounter(label: 'RX Frames', value: rxCount, bytes: rxBytes, color: blue, icon: Icons.south_west))]),
    const SizedBox(height: 8),
    Row(children: [Expanded(child: _TrafficCounter(label: 'Errors', value: errorCount, bytes: 0, color: Colors.red.shade700, icon: Icons.error_outline, showBytes: false)), const SizedBox(width: 8), Expanded(child: _TrafficCounter(label: 'Total Frames', value: txCount + rxCount, bytes: txBytes + rxBytes, color: navy, icon: Icons.swap_vert))]),
    const SizedBox(height: 14),
    Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('TX / RX Activity', style: TextStyle(fontWeight: FontWeight.bold, color: ink)), const SizedBox(height: 9), Row(children: [Icon(Icons.circle, size: 9, color: Colors.green.shade700), const SizedBox(width: 6), const Text('TX', style: TextStyle(fontSize: 12)), const SizedBox(width: 16), Icon(Icons.circle, size: 9, color: blue), const SizedBox(width: 6), const Text('RX', style: TextStyle(fontSize: 12)), const Spacer(), Text(connected ? 'LINK CONNECTED' : 'LINK OFFLINE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: connected ? Colors.green.shade700 : Colors.orange.shade800))]), const SizedBox(height: 8), ClipRRect(borderRadius: BorderRadius.circular(5), child: Row(children: [Expanded(child: Container(height: 7, color: Colors.green.shade600)), Expanded(child: Container(height: 7, color: blue))])) , const SizedBox(height: 6), const Text('Counters increase whenever a Modbus request or response frame is captured. RX frames are counted when a complete response is received; protocol errors are listed below.', style: TextStyle(fontSize: 11, color: Colors.blueGrey))])),
    const SizedBox(height: 14), const SectionTitle('TX / RX Communication Log'),
    if (logs.isEmpty) const InfoCard(icon: Icons.sync_alt, title: 'Waiting for communication', text: 'Connect using USB RS485 or IP Gateway, then read/write registers. TX and RX frames will appear here.'),
    ...logs.map((e) => Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: e.direction == 'TX' ? const Color(0xFFE6F7ED) : e.direction == 'ERROR' ? const Color(0xFFFFE9E9) : const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${e.direction}  •  ${e.note}', style: TextStyle(color: e.direction == 'TX' ? Colors.green.shade800 : e.direction == 'ERROR' ? Colors.red.shade800 : navy, fontWeight: FontWeight.bold)), if (e.hex.isNotEmpty) ...[const SizedBox(height: 6), SelectableText(e.hex, style: const TextStyle(fontFamily: 'monospace', fontSize: 13))]]))),
    const InfoCard(icon: Icons.tips_and_updates_outlined, title: 'Communication check', text: 'A successful TX followed by a valid RX response indicates a responding device. CRC, timeout, wrong Slave ID and Modbus exception details are shown in the log. A connected socket or USB adapter alone does not prove that the Modbus device is responding.')
  ]));
}

class _TrafficCounter extends StatelessWidget {
  const _TrafficCounter({required this.label, required this.value, required this.bytes, required this.color, required this.icon, this.showBytes = true});
  final String label; final int value, bytes; final Color color; final IconData icon; final bool showBytes;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icon, color: color, size: 18), const SizedBox(width: 6), Expanded(child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.blueGrey, fontWeight: FontWeight.w600)))]), const SizedBox(height: 5), Text('$value', style: TextStyle(fontSize: 25, color: color, fontWeight: FontWeight.bold)), if (showBytes) Text('$bytes bytes', style: const TextStyle(fontSize: 10, color: Colors.blueGrey))]));
}


class RegistersPage extends StatefulWidget {
  const RegistersPage({super.key, required this.engine, required this.connected, this.deviceName});
  final ModbusEngine engine;
  final bool connected;
  final String? deviceName;
  @override
  State<RegistersPage> createState() => _RegistersPageState();
}

class _RegistersPageState extends State<RegistersPage> {
  final address = TextEditingController(text: '0');
  final quantity = TextEditingController(text: '10');
  final slave = TextEditingController(text: '1');
  final value = TextEditingController(text: '0');
  final valuesText = TextEditingController(text: '100,200');
  final timeout = TextEditingController(text: '2');
  String function = '03 - Read Holding Registers';
  String result = 'Ready';
  List<int> values = [];
  bool busy = false, polling = false;
  Timer? pollTimer;
  DateTime? lastResponse;

  bool get isRead => function.startsWith('01') || function.startsWith('02') ||
      function.startsWith('03') || function.startsWith('04');

  Duration get requestTimeout {
    final seconds = int.tryParse(timeout.text) ?? 2;
    if (seconds < 1 || seconds > 60) {
      throw ArgumentError('Timeout must be between 1 and 60 seconds.');
    }
    return Duration(seconds: seconds);
  }

  Future<void> execute() async {
    if (busy) return;
    if (!isRead) {
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirm Modbus Write'),
          content: const Text('This command may change the connected device s
