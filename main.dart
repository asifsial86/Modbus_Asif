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
          content: const Text('This command may change the connected device settings or output state. Continue only if the function code, address and value have been verified from the device manual.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Send Write')),
          ],
        ),
      );
      if (approved != true || !mounted) return;
    }
    setState(() { busy = true; result = 'Waiting for response...'; });
    try {
      final id = int.parse(slave.text);
      final addr = int.parse(address.text);
      final qty = int.tryParse(quantity.text) ?? 1;
      List<int> response = [];
      if (function.startsWith('03')) {
        response = await widget.engine.readHoldingRegisters(slaveId: id, address: addr, quantity: qty, timeout: requestTimeout);
      } else if (function.startsWith('04')) {
        response = await widget.engine.readInputRegisters(slaveId: id, address: addr, quantity: qty, timeout: requestTimeout);
      } else if (function.startsWith('01')) {
        response = await widget.engine.readCoils(slaveId: id, address: addr, quantity: qty, timeout: requestTimeout);
      } else if (function.startsWith('02')) {
        response = await widget.engine.readDiscreteInputs(slaveId: id, address: addr, quantity: qty, timeout: requestTimeout);
      } else if (function.startsWith('06')) {
        await widget.engine.writeSingleRegister(slaveId: id, address: addr, value: int.parse(value.text), timeout: requestTimeout);
      } else if (function.startsWith('16')) {
        final parsed = valuesText.text.split(',').map((v) => int.parse(v.trim())).toList();
        await widget.engine.writeMultipleRegisters(slaveId: id, address: addr, values: parsed, timeout: requestTimeout);
      } else if (function.startsWith('15')) {
        final parsed = valuesText.text.split(',').map((v) {
          final bit = v.trim().toLowerCase();
          if (bit != '1' && bit != '0' && bit != 'true' &&
              bit != 'false' && bit != 'on' && bit != 'off') {
            throw FormatException('Invalid coil value: $v. Use 1/0 or true/false.');
          }
          return bit == '1' || bit == 'true' || bit == 'on';
        }).toList();
        await widget.engine.writeMultipleCoils(slaveId: id, address: addr, values: parsed, timeout: requestTimeout);
      } else if (function.startsWith('05')) {
        final raw = value.text.trim().toLowerCase();
        if (!['0', '1', 'true', 'false', 'on', 'off', 'ff00', '0000'].contains(raw)) {
          throw FormatException('Coil value must be 0/1, ON/OFF, FF00 or 0000.');
        }
        final coilValue = raw == '1' || raw == 'true' || raw == 'on' || raw == 'ff00';
        await widget.engine.writeSingleCoil(slaveId: id, address: addr, value: coilValue, timeout: requestTimeout);
      }
      if (!mounted) return;
      setState(() {
        values = response;
        lastResponse = DateTime.now();
        result = isRead ? 'SUCCESS • ${response.length} value(s) received' : 'SUCCESS • Write acknowledged by device';
      });
    } on TimeoutException catch (e) {
      if (mounted) setState(() => result = 'TIMEOUT • ${e.message ?? "No response"}');
    } catch (e) {
      if (mounted) setState(() => result = 'ERROR • $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void togglePolling(bool enabled) {
    pollTimer?.cancel();
    setState(() => polling = enabled);
    if (enabled) {
      if (!isRead) {
        setState(() => polling = false);
        return;
      }
      execute();
      pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted && !busy && polling) execute();
      });
    }
  }

  @override
  void dispose() {
    pollTimer?.cancel();
    address.dispose(); quantity.dispose(); slave.dispose();
    value.dispose(); valuesText.dispose(); timeout.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: widget.deviceName == null ? 'Modbus Poll / Read & Write' : '${widget.deviceName} Monitor',
    child: ListView(padding: const EdgeInsets.all(16), children: [
      StatusBanner(connected: widget.connected),
      const SizedBox(height: 12),
      const SectionTitle('Request Setup'),
      const FieldLabel('Function Code'),
      DropdownButtonFormField<String>(
        value: function,
        isExpanded: true,
        items: const [
          '01 - Read Coils', '02 - Read Discrete Inputs',
          '03 - Read Holding Registers', '04 - Read Input Registers',
          '05 - Write Single Coil', '06 - Write Single Register',
          '15 - Write Multiple Coils', '16 - Write Multiple Registers',
        ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) {
          setState(() => function = v ?? function);
          if (!isRead && polling) togglePolling(false);
        },
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _numberField('Slave / Unit ID', slave)),
        const SizedBox(width: 8),
        Expanded(child: _numberField('Start Address', address)),
      ]),
      const SizedBox(height: 10),
      if (isRead) _numberField('Quantity', quantity),
      if (function.startsWith('05') || function.startsWith('06')) ...[
        const FieldLabel('Value (coil: 0/1, register: 0–65535)'),
        TextField(controller: value, keyboardType: TextInputType.text),
        const SizedBox(height: 10),
      ],
      if (function.startsWith('16') || function.startsWith('15')) ...[
        FieldLabel(function.startsWith('16') ? 'Register Values (comma separated)' : 'Coil Values (comma separated: 1,0,1)'),
        TextField(controller: valuesText, maxLines: 2),
        const SizedBox(height: 10),
      ],
      _numberField('Timeout (seconds)', timeout),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: FilledButton.icon(
          onPressed: (!widget.connected || busy) ? null : execute,
          icon: Icon(busy ? Icons.hourglass_top : Icons.send),
          label: Text(busy ? 'Waiting...' : 'Send Request'),
        )),
        const SizedBox(width: 8),
        if (isRead) IconButton.filledTonal(
          tooltip: polling ? 'Stop polling' : 'Start 2-second polling',
          onPressed: !widget.connected ? null : () => togglePolling(!polling),
          icon: Icon(polling ? Icons.stop : Icons.repeat),
        ),
      ]),
      const SizedBox(height: 12),
      InfoCard(
        icon: result.startsWith('SUCCESS') ? Icons.check_circle : result.startsWith('TIMEOUT') ? Icons.timer_off : Icons.info_outline,
        title: 'Transaction Result',
        text: '$result${lastResponse == null ? "" : "\nLast response: ${lastResponse!.toLocal()}"}',
      ),
      const SizedBox(height: 14),
      const SectionTitle('Received Data'),
      if (values.isEmpty)
        const InfoCard(icon: Icons.table_chart, title: 'No values yet', text: 'After a successful read, returned values will appear here. Write acknowledgements are shown above.')
      else
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('#')),
                DataColumn(label: Text('Address')),
                DataColumn(label: Text('HEX / Bit')),
                DataColumn(label: Text('Decimal')),
              ],
              rows: List.generate(values.length, (i) => DataRow(cells: [
                DataCell(Text('${i + 1}')),
                DataCell(Text('${int.parse(address.text) + i}')),
                DataCell(Text(values[i] <= 1 ? '$values[i]' : '0x${values[i].toRadixString(16).padLeft(4, '0').toUpperCase()}')),
                DataCell(Text('${values[i]}')),
              ])),
            ),
          ),
        ),
      const SizedBox(height: 10),
      const InfoCard(icon: Icons.warning_amber, title: 'Write safety', text: 'Write functions can change device settings. Use them only after checking the device manual, register address, value scaling and write permission. Do not write to an unknown inverter or analyzer register.'),
    ]),
  );
}

Widget _numberField(String label, TextEditingController controller) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FieldLabel(label), TextField(controller: controller, keyboardType: TextInputType.number)]);

class DeviceMonitorPage extends StatelessWidget {
  const DeviceMonitorPage({
    super.key,
    required this.deviceName,
    required this.engine,
    required this.connected,
  });
  final String deviceName;
  final ModbusEngine engine;
  final bool connected;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: RegistersPage(
        engine: engine,
        connected: connected,
        deviceName: deviceName,
      ),
    ),
  );
}

class ProfilesPage extends StatelessWidget {
  const ProfilesPage({super.key, required this.onOpenDevice});
  final ValueChanged<String> onOpenDevice;

  @override
  Widget build(BuildContext context) {
    final analyzers = [
      'FICO Power Analyzer', 'FDM-96C Analyzer', 'TAB Power Analyzer',
      'Schneider Power Meter', 'Siemens Power Meter', 'Generic Modbus Analyzer',
    ];
    final inverters = [
      'Solis Inverter', 'Growatt Inverter', 'Deye Inverter',
      'Huawei Inverter', 'Generic Modbus Inverter',
    ];
    return PageFrame(
      title: 'Device Profiles',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Analyzer Monitors'),
          ...analyzers.map((name) => ProfileTile(
            name: name,
            icon: Icons.electric_meter,
            onTap: () => onOpenDevice(name),
          )),
          const SizedBox(height: 14),
          const SectionTitle('Inverter Monitors'),
          ...inverters.map((name) => ProfileTile(
            name: name,
            icon: Icons.solar_power,
            onTap: () => onOpenDevice(name),
          )),
          const SizedBox(height: 12),
          const InfoCard(
            icon: Icons.info_outline,
            title: 'Device-specific register maps',
            text: 'Each item opens its own monitor page. These pages currently use the universal Modbus read/write tester. Add the exact manufacturer and model register map before showing decoded voltage, current, power, frequency or energy values.',
          ),
        ],
      ),
    );
  }
}
class ProfileTile extends StatelessWidget {
  const ProfileTile({super.key, required this.name, required this.icon, required this.onTap});
  final String name;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    child: ListTile(
      leading: Icon(icon, color: blue),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: const Text('Open separate Modbus monitor'),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class SectionTitle extends StatelessWidget { const SectionTitle(this.text, {super.key}); final String text; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(text, style: const TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.bold))); }
class FieldLabel extends StatelessWidget { const FieldLabel(this.text, {super.key}); final String text; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(text, style: const TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 13))); }
class InfoCard extends StatelessWidget { const InfoCard({super.key, required this.icon, required this.title, required this.text}); final IconData icon; final String title, text; @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: blue), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(text, style: const TextStyle(color: Colors.blueGrey, height: 1.35))]))])); }
class StatusBanner extends StatelessWidget { const StatusBanner({super.key, required this.connected}); final bool connected; @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: connected ? const Color(0xFF16B94B) : Colors.orange.shade700, borderRadius: BorderRadius.circular(14)), child: Row(children: [const Icon(Icons.circle, color: Colors.white, size: 11), const SizedBox(width: 9), Text(connected ? 'CONNECTED' : 'NOT CONNECTED', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])); }


class DataDashboardPage extends StatelessWidget {
  const DataDashboardPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Data Dashboard')), body: ListView(padding: const EdgeInsets.all(16), children: [
    const InfoCard(icon: Icons.info_outline, title: 'Demo layout', text: 'These sample values are placeholders. Live engineering values will appear after a verified device register profile is configured.'),
    const SizedBox(height: 14), GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 1.55, mainAxisSpacing: 10, crossAxisSpacing: 10, children: const [
      MetricCard(label: 'Voltage', value: '-- V', icon: Icons.bolt), MetricCard(label: 'Current', value: '-- A', icon: Icons.electric_meter),
      MetricCard(label: 'Active Power', value: '-- kW', icon: Icons.flash_on), MetricCard(label: 'Energy', value: '-- kWh', icon: Icons.battery_charging_full),
      MetricCard(label: 'Frequency', value: '-- Hz', icon: Icons.waves), MetricCard(label: 'Power Factor', value: '--', icon: Icons.speed),
    ]), const SizedBox(height: 12), const InfoCard(icon: Icons.show_chart, title: 'Power trend', text: 'Trend chart will be enabled after polling and time-series storage are added.')
  ]));
}
class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.icon});
  final String label, value; final IconData icon;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: blue), const SizedBox(height: 7), Text(label, style: const TextStyle(color: Colors.blueGrey, fontSize: 12)), Text(value, style: const TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 20))]));
}
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Settings & Tools')), body: ListView(padding: const EdgeInsets.all(16), children: const [
    CardTile(icon: Icons.palette_outlined, title: 'Appearance', subtitle: 'Navy and white theme'),
    CardTile(icon: Icons.timer_outlined, title: 'Communication timeout', subtitle: 'Default: 2 seconds (starter setting)'),
    CardTile(icon: Icons.repeat, title: 'Retries and polling', subtitle: 'Automatic polling is not implemented yet'),
    CardTile(icon: Icons.file_download_outlined, title: 'Data log / Export', subtitle: 'CSV export is planned for the next version'),
    CardTile(icon: Icons.settings_ethernet, title: 'Register Map Manager', subtitle: 'Vendor-specific maps must be added and verified'),
    CardTile(icon: Icons.info_outline, title: 'About App', subtitle: 'Modbus Analyzer — starter build 1.0.0'),
    SizedBox(height: 12), InfoCard(icon: Icons.verified_user_outlined, title: 'Safety and accuracy', text: 'Do not write registers or change inverter settings until the exact device manual, address base, scaling and data format have been verified.'),
  ]));
}
class CardTile extends StatelessWidget {
  const CardTile({super.key, required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title, subtitle;
  @override Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, child: ListTile(leading: Icon(icon, color: blue), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right)));
}
