import 'package:flutter/services.dart';

class PrinterDiagnosticsService {
  PrinterDiagnosticsService._();

  static final PrinterDiagnosticsService instance = PrinterDiagnosticsService._();
  static const MethodChannel _channel = MethodChannel(
    'keto/printer_diagnostics',
  );

  Future<Map<String, dynamic>> collect() async {
    final build = await _getMap('getBuildInfo');
    final usb = await _getListOfMaps('getUsbDevices');
    final serial = await _getStringList('getSerialPorts');
    return {
      'build': build,
      'usb': usb,
      'serial': serial,
    };
  }

  Future<String> buildReport() async {
    final data = await collect();
    final buffer = StringBuffer();

    final build = data['build'] as Map<String, dynamic>? ?? {};
    buffer.writeln('Build');
    if (build.isEmpty) {
      buffer.writeln('  <unavailable>');
    } else {
      for (final entry in build.entries) {
        buffer.writeln('  ${entry.key}: ${entry.value}');
      }
    }

    final usb = data['usb'] as List<Map<String, dynamic>>? ?? [];
    buffer.writeln('');
    buffer.writeln('USB devices (${usb.length})');
    if (usb.isEmpty) {
      buffer.writeln('  <none>');
    } else {
      for (final device in usb) {
        buffer.writeln('  - deviceName: ${device['deviceName']}');
        buffer.writeln(
          '    vid/pid: ${device['vendorId']}:${device['productId']}',
        );
        buffer.writeln(
          '    manufacturer: ${device['manufacturerName']}',
        );
        buffer.writeln(
          '    product: ${device['productName']}',
        );
        buffer.writeln(
          '    class/subclass/protocol: '
          '${device['deviceClass']}/${device['deviceSubclass']}/'
          '${device['deviceProtocol']}',
        );
        final interfaces = device['interfaces'] as List<dynamic>? ?? [];
        for (final iface in interfaces) {
          if (iface is! Map) continue;
          buffer.writeln(
            '    interface ${iface['id']}: '
            '${iface['interfaceClass']}/'
            '${iface['interfaceSubclass']}/'
            '${iface['interfaceProtocol']} '
            '(endpoints ${iface['endpointCount']})',
          );
        }
      }
    }

    final serial = data['serial'] as List<String>? ?? [];
    buffer.writeln('');
    buffer.writeln('Serial ports (${serial.length})');
    if (serial.isEmpty) {
      buffer.writeln('  <none>');
    } else {
      for (final port in serial) {
        buffer.writeln('  - $port');
      }
    }

    return buffer.toString().trimRight();
  }

  Future<Map<String, dynamic>> _getMap(String method) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(method);
      if (raw == null) return <String, dynamic>{};
      return raw.map((key, value) => MapEntry(key.toString(), value));
    } on PlatformException {
      return <String, dynamic>{};
    } on MissingPluginException {
      return <String, dynamic>{};
    }
  }

  Future<List<Map<String, dynamic>>> _getListOfMaps(String method) async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(method) ?? [];
      return raw
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();
    } on PlatformException {
      return <Map<String, dynamic>>[];
    } on MissingPluginException {
      return <Map<String, dynamic>>[];
    }
  }

  Future<List<String>> _getStringList(String method) async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(method) ?? [];
      return raw.map((entry) => entry.toString()).toList();
    } on PlatformException {
      return <String>[];
    } on MissingPluginException {
      return <String>[];
    }
  }
}
