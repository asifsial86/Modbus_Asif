import 'dart:async';
import 'dart:io';

import 'package:usb_serial_next/usb_serial_next.dart';

enum LinkType { none, usbRtu, modbusTcp, rtuOverTcp }

class WireEvent {
  const WireEvent(this.direction, this.bytes, {this.note = ''});
  final String direction;
  final List<int> bytes;
  final String note;
  String get hex => bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
}

class ModbusEngine {
  UsbSerialPort? _usb;
  Socket? _socket;
  StreamSubscription<List<int>>? _usbSub;
  StreamSubscription<List<int>>? _socketSub;
  final List<int> _rxBuffer = <int>[];
  Completer<void>? _dataArrived;
  final StreamController<WireEvent> _events =
      StreamController<WireEvent>.broadcast();
  int _transactionId = 0;
  bool _busy = false;
  bool _tcpUsesRtuFraming = false;

  Stream<WireEvent> get events => _events.stream;
  bool get isConnected => _usb != null || _socket != null;
  bool get isBusy => _busy;
  LinkType get linkType {
    if (_usb != null) return LinkType.usbRtu;
    if (_socket != null) {
      return _tcpUsesRtuFraming ? LinkType.rtuOverTcp : LinkType.modbusTcp;
    }
    return LinkType.none;
  }

  Future<List<dynamic>> listUsbDevices() async {
    if (!UsbSerial.isSupported) {
      throw UnsupportedError('USB Serial is supported on Android only.');
    }
    final devices = await UsbSerial.instance.listDevices();
    return devices.where((d) => d.isSerial).toList();
  }

  Future<void> connectUsb(
    dynamic device, {
    int baudRate = 9600,
    int dataBits = 8,
    Parity parity = Parity.none,
    StopBits stopBits = StopBits.one,
  }) async {
    await disconnect();
    final port = await UsbSerial.instance.open(
      device,
      config: SerialConfig(
        baudRate: baudRate,
        dataBits: dataBits,
        parity: parity,
        stopBits: stopBits,
      ),
    );
    _usb = port;
    _usbSub = port.input.listen(
      (data) => _pushBytes(data),
      onError: (Object error) => _pushError(error),
      onDone: () => _pushError(StateError('USB device disconnected')),
    );
  }

  Future<void> connectTcp(
    String host,
    int port, {
    bool rtuOverTcp = false,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    await disconnect();
    final socket = await Socket.connect(host, port, timeout: timeout);
    _tcpUsesRtuFraming = rtuOverTcp;
    _socket = socket;
    _socketSub = socket.listen(
      (data) => _pushBytes(data),
      onError: (Object error) => _pushError(error),
      onDone: () => _pushError(StateError('Gateway closed the connection')),
    );
  }

  void _pushBytes(List<int> data) {
    _rxBuffer.addAll(data);
    final waiter = _dataArrived;
    if (waiter != null && !waiter.isCompleted) waiter.complete();
    _dataArrived = null;
  }

  void _pushError(Object error) {
    final waiter = _dataArrived;
    if (waiter != null && !waiter.isCompleted) waiter.completeError(error);
    _dataArrived = null;
  }

  Future<List<int>> _take(int count, Duration timeout) async {
    final deadline = DateTime.now().add(timeout);
    while (_rxBuffer.length < count) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('TIMEOUT: no response / incomplete frame');
      }
      final waiter = Completer<void>();
      _dataArrived = waiter;
      // Recheck after registering the waiter to avoid losing a fast packet.
      if (_rxBuffer.length >= count) {
        _dataArrived = null;
        break;
      }
      try {
        await waiter.future.timeout(remaining);
      } on TimeoutException {
        if (_rxBuffer.length < count) {
          throw TimeoutException('TIMEOUT: no response / incomplete frame');
        }
      }
    }
    final result = _rxBuffer.sublist(0, count);
    _rxBuffer.removeRange(0, count);
    return result;
  }

  void _validate(int slave, int address) {
    if (!isConnected) throw StateError('Connect to a device first.');
    if (slave < 1 || slave > 247) {
      throw ArgumentError('Slave / Unit ID must be 1–247.');
    }
    if (address < 0 || address > 65535) {
      throw ArgumentError('Address must be 0–65535.');
    }
    if (_busy) throw StateError('Another Modbus request is still running.');
  }

  void _validateQuantity(int quantity, int max) {
    if (quantity < 1 || quantity > max) {
      throw ArgumentError('Quantity must be 1–$max.');
    }
  }

  Future<List<int>> readHoldingRegisters({
    required int slaveId,
    required int address,
    required int quantity,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(quantity, 125);
    return _requestRead(slaveId, 3, address, quantity, timeout);
  }

  Future<List<int>> readInputRegisters({
    required int slaveId,
    required int address,
    required int quantity,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(quantity, 125);
    return _requestRead(slaveId, 4, address, quantity, timeout);
  }

  Future<List<int>> readCoils({
    required int slaveId,
    required int address,
    required int quantity,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(quantity, 2000);
    final bytes = await _requestPdu(
      slaveId, 1, _u16(address) + _u16(quantity), timeout,
    );
    if (bytes.length < 2 || bytes[1] != (quantity + 7) ~/ 8) {
      throw const FormatException('Invalid coil response byte count.');
    }
    return _unpackBits(bytes.sublist(2), quantity);
  }

  Future<List<int>> readDiscreteInputs({
    required int slaveId,
    required int address,
    required int quantity,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(quantity, 2000);
    final bytes = await _requestPdu(
      slaveId, 2, _u16(address) + _u16(quantity), timeout,
    );
    if (bytes.length < 2 || bytes[1] != (quantity + 7) ~/ 8) {
      throw const FormatException('Invalid discrete-input response byte count.');
    }
    return _unpackBits(bytes.sublist(2), quantity);
  }

  Future<void> writeSingleRegister({
    required int slaveId,
    required int address,
    required int value,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    if (value < 0 || value > 65535) {
      throw ArgumentError('Register value must be 0–65535.');
    }
    final response = await _requestPdu(
      slaveId, 6, _u16(address) + _u16(value), timeout,
    );
    if (response.length != 5) {
      throw const FormatException('Invalid function 06 response.');
    }
  }

  Future<void> writeMultipleRegisters({
    required int slaveId,
    required int address,
    required List<int> values,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(values.length, 123);
    if (values.any((v) => v < 0 || v > 65535)) {
      throw ArgumentError('Every register value must be 0–65535.');
    }
    final data = <int>[];
    for (final value in values) {
      data.addAll(_u16(value));
    }
    final pdu = <int>[
      ..._u16(address),
      ..._u16(values.length),
      data.length,
      ...data,
    ];
    final response = await _requestPdu(slaveId, 16, pdu, timeout);
    if (response.length != 5) {
      throw const FormatException('Invalid function 16 response.');
    }
  }

  Future<void> writeSingleCoil({
    required int slaveId,
    required int address,
    required bool value,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    final response = await _requestPdu(
      slaveId, 5, [..._u16(address), ...(value ? [0xff, 0x00] : [0x00, 0x00])],
      timeout,
    );
    if (response.length != 5) {
      throw const FormatException('Invalid function 05 response.');
    }
  }

  Future<void> writeMultipleCoils({
    required int slaveId,
    required int address,
    required List<bool> values,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _validate(slaveId, address);
    _validateQuantity(values.length, 1968);
    final packed = List<int>.filled((values.length + 7) ~/ 8, 0);
    for (var i = 0; i < values.length; i++) {
      if (values[i]) packed[i ~/ 8] |= (1 << (i % 8));
    }
    final pdu = <int>[
      ..._u16(address),
      ..._u16(values.length),
      packed.length,
      ...packed,
    ];
    final response = await _requestPdu(slaveId, 15, pdu, timeout);
    if (response.length != 5) {
      throw const FormatException('Invalid function 15 response.');
    }
  }

  Future<List<int>> _requestRead(
    int slave,
    int function,
    int address,
    int quantity,
    Duration timeout,
  ) async {
    final response = await _requestPdu(
      slave, function, [..._u16(address), ..._u16(quantity)], timeout,
    );
    if (response.length < 2) {
      throw const FormatException('Short register response.');
    }
    final byteCount = response[1];
    if (byteCount != quantity * 2 || response.length != byteCount + 2) {
      throw FormatException(
        'Invalid byte count: expected ${quantity * 2}, received $byteCount.',
      );
    }
    return _words(response.sublist(2));
  }

  Future<List<int>> _requestPdu(
    int slave,
    int function,
    List<int> data,
    Duration timeout,
  ) async {
    if (!isConnected) throw StateError('Connect to a device first.');
    if (_busy) throw StateError('Another Modbus request is still running.');
    _busy = true;
    _rxBuffer.clear();
    try {
      final pdu = <int>[function, ...data];
      if (_usb != null || _tcpUsesRtuFraming) {
        final frame = <int>[slave, ...pdu];
        final crc = _crc16(frame);
        frame..add(crc & 0xff)..add((crc >> 8) & 0xff);
        _events.add(WireEvent('TX', frame,
            note: _usb != null ? 'Modbus RTU / USB' : 'RTU over TCP'));
        if (_usb != null) {
          await _usb!.write(frame, timeout: timeout);
        } else {
          _socket!.add(frame);
          await _socket!.flush();
        }
        final first = await _take(2, timeout);
        if (first[0] != slave) {
          throw const FormatException('Unexpected Slave ID in response.');
        }
        final isException = first[1] == (function | 0x80);
        late final List<int> tail;
        if (isException) {
          tail = await _take(3, timeout); // exception code + CRC
        } else if (function == 1 || function == 2 || function == 3 || function == 4) {
          final byteCount = (await _take(1, timeout))[0];
          tail = [byteCount, ...await _take(byteCount + 2, timeout)];
        } else {
          tail = await _take(6, timeout); // address, value/quantity, CRC
        }
        final response = <int>[...first, ...tail];
        _events.add(WireEvent('RX', response,
            note: _usb != null ? 'Modbus RTU / USB' : 'RTU over TCP'));
        _checkCrc(response);
        if (isException) {
          throw Exception(
            'MODBUS EXCEPTION ${response[2]} (0x${response[2].toRadixString(16).padLeft(2, '0')})',
          );
        }
        if (response[1] != function) {
          throw const FormatException('Unexpected function code.');
        }
        if (function == 1 || function == 2 || function == 3 || function == 4) {
          return [function, response[2], ...response.sublist(3, response.length - 2)];
        }
        return response.sublist(1, response.length - 2);
      }

      final tid = (_transactionId + 1) & 0xffff;
      _transactionId = tid;
      final mbap = <int>[
        ..._u16(tid), 0, 0, ..._u16(pdu.length + 1), slave, ...pdu,
      ];
      _events.add(WireEvent('TX', mbap, note: 'Modbus TCP / MBAP'));
      _socket!.add(mbap);
      await _socket!.flush();
      final header = await _take(7, timeout);
      final responseTid = (header[0] << 8) | header[1];
      final length = (header[4] << 8) | header[5];
      if (responseTid != tid || header[2] != 0 || header[3] != 0 ||
          header[6] != slave || length < 2 || length > 254) {
        throw const FormatException('Invalid Modbus TCP MBAP header.');
      }
      final responsePdu = await _take(length - 1, timeout);
      final response = <int>[...header, ...responsePdu];
      _events.add(WireEvent('RX', response, note: 'Modbus TCP / MBAP'));
      if (responsePdu[0] == (function | 0x80)) {
        if (responsePdu.length < 2) {
          throw const FormatException('Malformed Modbus exception response.');
        }
        throw Exception('MODBUS EXCEPTION ${responsePdu[1]}');
      }
      if (responsePdu[0] != function) {
        throw const FormatException('Unexpected function code.');
      }
      return responsePdu;
    } on TimeoutException catch (e) {
      _events.add(WireEvent('ERROR', const [], note: e.message ?? 'TIMEOUT'));
      rethrow;
    } catch (e) {
      _events.add(WireEvent('ERROR', const [], note: e.toString()));
      rethrow;
    } finally {
      _busy = false;
    }
  }

  List<int> _unpackBits(List<int> bytes, int quantity) {
    final result = <int>[];
    for (var i = 0; i < quantity; i++) {
      result.add((bytes[i ~/ 8] >> (i % 8)) & 1);
    }
    return result;
  }

  List<int> _words(List<int> bytes) {
    final result = <int>[];
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      result.add((bytes[i] << 8) | bytes[i + 1]);
    }
    return result;
  }

  List<int> _u16(int value) => [(value >> 8) & 0xff, value & 0xff];

  int _crc16(List<int> bytes) {
    var crc = 0xffff;
    for (final byte in bytes) {
      crc ^= byte;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xA001 : crc >> 1;
      }
    }
    return crc & 0xffff;
  }

  void _checkCrc(List<int> frame) {
    if (frame.length < 4) throw const FormatException('RTU frame too short.');
    final received = frame[frame.length - 2] | (frame.last << 8);
    final calculated = _crc16(frame.sublist(0, frame.length - 2));
    if (received != calculated) throw const FormatException('CRC ERROR.');
  }

  Future<void> disconnect() async {
    await _usbSub?.cancel();
    await _socketSub?.cancel();
    _usbSub = null;
    _socketSub = null;
    await _usb?.close();
    _usb = null;
    _socket?.destroy();
    _socket = null;
    _tcpUsesRtuFraming = false;
    _rxBuffer.clear();
    _dataArrived = null;
  }

  Future<void> dispose() async {
    await disconnect();
    await _events.close();
  }
}
