import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_pos_printer_platform/flutter_pos_printer_platform.dart'
    as lib;
import 'package:permission_handler/permission_handler.dart';
import '../models/models.dart';
import '../services/printer_diagnostics_service.dart';
import '../services/pos_printer_service.dart';
import '../services/printer_catalog.dart';
import '../theme.dart';

class PrinterSettingsDialog extends StatefulWidget {
  final PrinterSettings? initialSettings;
  final Map<String, dynamic> strings;

  const PrinterSettingsDialog({
    super.key,
    this.initialSettings,
    required this.strings,
  });

  @override
  State<PrinterSettingsDialog> createState() => _PrinterSettingsDialogState();
}

class _PrinterSettingsDialogState extends State<PrinterSettingsDialog> {
  late PrinterType _type;
  late TextEditingController _hostCtrl;
  late TextEditingController _portCtrl;
  late int _paperSize;

  // For Bluetooth/USB
  List<lib.PrinterDevice> _devices = [];
  lib.PrinterDevice? _selectedDevice;
  bool _isScanning = false;
  StreamSubscription? _scanSubscription;
  String? _savedVendorId;
  String? _savedProductId;
  String? _savedMacAddress;
  String? _savedDeviceName;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSettings;
    _type = s?.type ?? PrinterType.network;
    _hostCtrl = TextEditingController(text: s?.host ?? '192.168.1.100');
    _portCtrl = TextEditingController(text: (s?.port ?? 9100).toString());
    _paperSize = s?.paperSize ?? 80;

    _savedVendorId = s?.vendorId;
    _savedProductId = s?.productId;
    _savedMacAddress = s?.macAddress;
    _savedDeviceName = s?.deviceName;

    // If we have a saved device for BT/USB, try to represent it
    if (_type != PrinterType.network) {
      // We can't reconstruct the full PrinterDevice object easily without scanning,
      // but we can show what was saved.
    }
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _stopScan();
    super.dispose();
  }

  void _stopScan() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    if (mounted) {
      setState(() => _isScanning = false);
    }
  }

  Future<void> _startScan() async {
    _stopScan();

    if (_type == PrinterType.bluetooth) {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.location,
      ].request();
    }
    if (!mounted) return;

    setState(() {
      _devices = [];
      _isScanning = true;
    });

    try {
      _scanSubscription = PosPrinterService.instance.scan(_type).listen((
        devices,
      ) {
        if (mounted) {
          setState(() {
            _devices = devices;
            // Try to auto-select if matches saved
            if (_selectedDevice == null) {
              if (_type == PrinterType.usb && _savedVendorId != null) {
                final found = devices
                    .where(
                      (d) =>
                          d.vendorId == _savedVendorId &&
                          d.productId == _savedProductId,
                    )
                    .firstOrNull;
                if (found != null) _selectedDevice = found;
              } else if (_type == PrinterType.bluetooth &&
                  _savedMacAddress != null) {
                final found = devices
                    .where((d) => d.address == _savedMacAddress)
                    .firstOrNull;
                if (found != null) _selectedDevice = found;
              }
            }
          });
        }
      });
    } catch (e) {
      _stopScan();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Scan failed: $e')));
    }
  }

  void _save() {
    final host = _hostCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 9100;

    String? vendorId = _savedVendorId;
    String? productId = _savedProductId;
    String? macAddress = _savedMacAddress;
    String? deviceName = _savedDeviceName;

    if (_type == PrinterType.usb || _type == PrinterType.bluetooth) {
      if (_selectedDevice != null) {
        vendorId = _selectedDevice!.vendorId;
        productId = _selectedDevice!.productId;
        macAddress = _selectedDevice!.address;
        deviceName = _selectedDevice!.name;
      }
    }

    final newSettings = PrinterSettings(
      type: _type,
      host: host,
      port: port,
      paperSize: _paperSize,
      vendorId: vendorId,
      productId: productId,
      macAddress: macAddress,
      deviceName: deviceName,
    );

    PosPrinterService.instance.saveSettings(newSettings);
    Navigator.pop(context, true);
  }

  Future<void> _showDiagnostics() async {
    final report = await PrinterDiagnosticsService.instance.buildReport();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.strings['printerDiagnostics'] ?? 'Printer diagnostics',
        ),
        content: SingleChildScrollView(child: SelectableText(report)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.strings['cancel'] ?? 'Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCatalog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['printerCatalog'] ?? 'Printer catalog'),
        content: SizedBox(
          width: 480,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: PrinterCatalog.models.length,
            separatorBuilder: (context, index) => const Divider(height: 16),
            itemBuilder: (context, index) {
              final model = PrinterCatalog.models[index];
              final interfaces = model.interfaces.join(' · ');
              final paper = model.paperSizes.map((e) => '${e}mm').join(' / ');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${model.brand} — ${model.model}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text('Interfaces: $interfaces'),
                  Text('Paper: $paper'),
                  if (model.notes.isNotEmpty) Text(model.notes),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.strings['cancel'] ?? 'Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.strings['printerSettings'] ?? 'Printer Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Connection Type Dropdown
            DropdownButtonFormField<PrinterType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Connection Type'),
              items: const [
                DropdownMenuItem(
                  value: PrinterType.network,
                  child: Text('Network (WiFi/LAN)'),
                ),
                DropdownMenuItem(
                  value: PrinterType.bluetooth,
                  child: Text('Bluetooth'),
                ),
                DropdownMenuItem(value: PrinterType.usb, child: Text('USB')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _type = val;
                    _devices = [];
                    _selectedDevice = null;
                    _stopScan();
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Network Fields
            if (_type == PrinterType.network) ...[
              TextField(
                controller: _hostCtrl,
                decoration: InputDecoration(
                  labelText: widget.strings['printerIp'] ?? 'Printer IP',
                  hintText: '192.168.1.100',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _portCtrl,
                decoration: InputDecoration(
                  labelText: widget.strings['printerPort'] ?? 'Printer Port',
                  hintText: '9100',
                ),
                keyboardType: TextInputType.number,
              ),
            ],

            // Bluetooth/USB Fields
            if (_type == PrinterType.bluetooth || _type == PrinterType.usb) ...[
              if (_savedDeviceName != null && _selectedDevice == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    'Saved: $_savedDeviceName',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isScanning ? _stopScan : _startScan,
                      icon: Icon(_isScanning ? Icons.stop : Icons.search),
                      label: Text(
                        _isScanning ? 'Stop Scanning' : 'Scan Devices',
                      ),
                    ),
                  ),
                  if (_isScanning)
                    const Padding(
                      padding: EdgeInsets.only(left: 8.0),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: _devices.isEmpty
                    ? Center(
                        child: Text(
                          _isScanning ? 'Scanning...' : 'No devices found',
                        ),
                      )
                    : ListView.builder(
                        itemCount: _devices.length,
                        itemBuilder: (context, index) {
                          final device = _devices[index];
                          final isSelected = _selectedDevice == device;
                          return ListTile(
                            dense: true,
                            title: Text(device.name),
                            subtitle: Text(
                              _type == PrinterType.usb
                                  ? 'ID: ${device.vendorId}:${device.productId}'
                                  : device.address ?? '',
                            ),
                            selected: isSelected,
                            selectedTileColor:
                                KetoTheme.accent.withValues(alpha: 0.1),
                            onTap: () {
                              setState(() {
                                _selectedDevice = device;
                              });
                            },
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: KetoTheme.accent,
                                  )
                                : null,
                          );
                        },
                      ),
              ),
            ],

            const SizedBox(height: 16),

            // Paper Size
            DropdownButtonFormField<int>(
              initialValue: _paperSize,
              decoration: const InputDecoration(labelText: 'Paper Size'),
              items: const [
                DropdownMenuItem(value: 58, child: Text('58mm')),
                DropdownMenuItem(value: 80, child: Text('80mm')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _paperSize = val);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _showCatalog,
          child: Text(widget.strings['printerCatalog'] ?? 'Printer catalog'),
        ),
        TextButton(
          onPressed: _showDiagnostics,
          child: Text(
            widget.strings['printerDiagnostics'] ?? 'Printer diagnostics',
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.strings['cancel'] ?? 'Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.strings['save'] ?? 'Save'),
        ),
      ],
    );
  }
}
