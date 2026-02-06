import 'dart:async';

import 'package:arabic_reshaper/arabic_reshaper.dart';
import 'package:bidi/bidi.dart' as bidi;
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_pos_printer_platform/flutter_pos_printer_platform.dart'
    as lib;
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';

import '../models/models.dart';
import 'local_storage_service.dart';

class ReceiptLine {
  final String name;
  final int quantity;
  final String price;
  final List<String> notes;

  const ReceiptLine({
    required this.name,
    required this.quantity,
    required this.price,
    this.notes = const [],
  });
}

class PosPrinterService {
  PosPrinterService._();

  static final PosPrinterService instance = PosPrinterService._();
  final LocalStorageService _storage = LocalStorageService.instance;
  final lib.PrinterManager _printerManager = lib.PrinterManager.instance;
  Future<void> _printQueue = Future.value();
  static final RegExp _arabicRegex = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]',
  );

  PrinterSettings? loadSettings() => _storage.loadPrinterSettings();

  Future<void> saveSettings(PrinterSettings settings) =>
      _storage.savePrinterSettings(settings);

  Future<PrinterSettings?> autoDetectSettings({
    Duration timeout = const Duration(seconds: 2),
    bool includeBluetooth = false,
    bool includeNetwork = false,
  }) async {
    final usbDevice = await _scanFirstDevice(
      PrinterType.usb,
      timeout,
    );
    if (usbDevice != null &&
        usbDevice.vendorId != null &&
        usbDevice.productId != null) {
      return PrinterSettings(
        type: PrinterType.usb,
        host: '',
        vendorId: usbDevice.vendorId,
        productId: usbDevice.productId,
        deviceName: usbDevice.name,
      );
    }

    if (includeBluetooth) {
      final btDevice = await _scanFirstDevice(
        PrinterType.bluetooth,
        timeout,
      );
      if (btDevice != null && btDevice.address != null) {
        return PrinterSettings(
          type: PrinterType.bluetooth,
          host: '',
          macAddress: btDevice.address,
          deviceName: btDevice.name,
        );
      }
    }

    if (includeNetwork) {
      final netDevice = await _scanFirstDevice(
        PrinterType.network,
        timeout,
      );
      if (netDevice != null && netDevice.address != null) {
        return PrinterSettings(
          type: PrinterType.network,
          host: netDevice.address ?? '',
          port: 9100,
          deviceName: netDevice.name,
        );
      }
    }

    return null;
  }

  Future<PrinterSettings?> autoDetectAny({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    // Try USB, then Bluetooth, then Network.
    return autoDetectSettings(
      timeout: timeout,
      includeBluetooth: true,
      includeNetwork: true,
    );
  }

  Stream<List<lib.PrinterDevice>> scan(PrinterType type) {
    final controller = StreamController<List<lib.PrinterDevice>>();
    final devices = <lib.PrinterDevice>[];
    final mappedType = _mapPrinterType(type);
    late final StreamSubscription<lib.PrinterDevice> subscription;

    subscription = _printerManager.discovery(type: mappedType).listen(
      (device) {
        if (_containsDevice(devices, device)) return;
        devices.add(device);
        controller.add(List.unmodifiable(devices));
      },
      onError: controller.addError,
      onDone: controller.close,
    );

    controller.onCancel = () async {
      await subscription.cancel();
    };

    return controller.stream;
  }

  Future<void> printReceipt({
    PrinterSettings? settings,
    required String restaurantName,
    String? logoAssetPath,
    String? orderNumber,
    String? tableLabel,
    String? staffLabel,
    String? staffName,
    required String customerLabel,
    required String customerName,
    String? orderTypeLabel,
    String? orderType,
    required List<ReceiptLine> lines,
    required String totalLabel,
    required String totalValue,
    required String currency,
    String? thankYouMessage,
    DateTime? printedAt,
  }) async {
    var resolvedSettings = settings ?? loadSettings();
    if (resolvedSettings == null || !resolvedSettings.isValid) {
      resolvedSettings = await autoDetectAny();
    }
    if (resolvedSettings == null || !resolvedSettings.isValid) {
      throw Exception('Printer settings missing');
    }

    final profile = await CapabilityProfile.load();
    final paper =
        resolvedSettings.paperSize == 58 ? PaperSize.mm58 : PaperSize.mm80;
    final generator = Generator(paper, profile);
    final bytes = <int>[];

    final logoPath = logoAssetPath ?? 'assets/mazinlogo.jpeg';
    final logo = await _loadLogo(
      logoPath,
      maxWidthPx: _logoTargetWidthPx(paper),
    );
    if (logo != null) {
      bytes.addAll(generator.image(logo, align: PosAlign.center));
      bytes.addAll(generator.feed(1));
    }

    final isSmallPaper = paper == PaperSize.mm58;
    bytes.addAll(
      generator.text(
        _shapeText(restaurantName),
        styles: PosStyles(
          align: PosAlign.center,
          bold: true,
          height: isSmallPaper ? PosTextSize.size1 : PosTextSize.size2,
          width: isSmallPaper ? PosTextSize.size1 : PosTextSize.size2,
        ),
        linesAfter: 1,
      ),
    );

    final orderText = orderNumber?.trim() ?? '';
    if (orderText.isNotEmpty) {
      bytes.addAll(
        generator.text(
          _shapeText(orderText),
          styles: const PosStyles(align: PosAlign.center, bold: true),
        ),
      );
    }

    final tableText = tableLabel?.trim() ?? '';
    if (tableText.isNotEmpty) {
      bytes.addAll(
        generator.text(
          _shapeText(tableText),
          styles: const PosStyles(align: PosAlign.center),
        ),
      );
    }

    final staffLabelText = staffLabel?.trim() ?? '';
    final staffNameText = staffName?.trim() ?? '';
    if (staffLabelText.isNotEmpty || staffNameText.isNotEmpty) {
      final staffLine = [staffLabelText, staffNameText]
          .where((part) => part.isNotEmpty)
          .join(' ');
      bytes.addAll(
        generator.text(
          _shapeText(staffLine),
          styles: const PosStyles(align: PosAlign.center),
        ),
      );
    }

    final nameTrimmed = customerName.trim();
    if (nameTrimmed.isNotEmpty) {
      bytes.addAll(
        generator.text(
          _shapeText('$customerLabel $nameTrimmed'),
          styles: const PosStyles(align: PosAlign.center, bold: true),
        ),
      );
    }

    final typeLabelText = orderTypeLabel?.trim() ?? '';
    final typeValueText = orderType?.trim() ?? '';
    if (typeLabelText.isNotEmpty || typeValueText.isNotEmpty) {
      final typeLine = [typeLabelText, typeValueText]
          .where((part) => part.isNotEmpty)
          .join(' ');
      bytes.addAll(
        generator.text(
          _shapeText(typeLine),
          styles: const PosStyles(align: PosAlign.center, bold: true),
        ),
      );
    }

    bytes.addAll(generator.hr());

    for (final line in lines) {
      final lineName = _shapeText(line.name);
      final linePrice = _shapeText(line.price);
      bytes.addAll(
        generator.row(
          [
            PosColumn(
              text: '${line.quantity}x',
              width: 2,
              styles: const PosStyles(bold: true),
            ),
            PosColumn(
              text: lineName,
              width: 8,
              styles: PosStyles(align: _textAlign(line.name)),
            ),
            PosColumn(
              text: linePrice,
              width: 2,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ],
        ),
      );
      if (line.notes.isNotEmpty) {
        for (final note in line.notes) {
          final trimmed = note.trim();
          if (trimmed.isEmpty) continue;
          bytes.addAll(
            generator.text(
              _shapeText('- $trimmed'),
              styles: PosStyles(
                align: _textAlign(trimmed),
                height: PosTextSize.size1,
                width: PosTextSize.size1,
              ),
            ),
          );
        }
      }
    }

    bytes.addAll(generator.hr());
    final totalText = [totalValue.trim(), currency.trim()]
        .where((part) => part.isNotEmpty)
        .join(' ');
    bytes.addAll(
      generator.row(
        [
          PosColumn(
            text: _shapeText(totalLabel),
            width: 8,
            styles: const PosStyles(bold: true),
          ),
          PosColumn(
            text: _shapeText(totalText),
            width: 4,
            styles: const PosStyles(align: PosAlign.right, bold: true),
          ),
        ],
      ),
    );
    final time = printedAt ?? DateTime.now();
    final formatted = DateFormat('yyyy-MM-dd HH:mm').format(time);
    bytes.addAll(
      generator.text(
        formatted,
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    final thanksText = thankYouMessage?.trim() ?? '';
    if (thanksText.isNotEmpty) {
      bytes.addAll(
        generator.text(
          _shapeText(thanksText),
          styles: const PosStyles(align: PosAlign.center),
          linesAfter: 1,
        ),
      );
    }
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.cut());

    await _enqueuePrint(() => _sendBytesWithRetry(resolvedSettings, bytes));
  }

  Future<void> _enqueuePrint(Future<void> Function() job) {
    _printQueue = _printQueue.then((_) => job());
    return _printQueue;
  }

  Future<void> _sendBytesWithRetry(
    PrinterSettings? settings,
    List<int> bytes,
  ) async {
    if (settings == null) {
      throw Exception('Printer settings missing');
    }
    const maxAttempts = 3;
    Object? lastError;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        await _sendBytes(settings, bytes);
        return;
      } catch (e) {
        lastError = e;
        // Fallback: try any available printer (USB/Bluetooth) if initial send fails.
        final fallback = await autoDetectAny();
        if (fallback != null && fallback.isValid) {
          try {
            await _sendBytes(fallback, bytes);
            return;
          } catch (e) {
            lastError = e;
          }
        }
        // Backoff before retrying.
        await Future.delayed(Duration(milliseconds: 600 * (attempt + 1)));
      }
    }
    if (lastError != null) throw lastError;
  }

  bool _containsDevice(
    List<lib.PrinterDevice> devices,
    lib.PrinterDevice device,
  ) {
    return devices.any((existing) {
      if (device.address != null || existing.address != null) {
        return existing.address == device.address;
      }
      if (device.vendorId != null || existing.vendorId != null) {
        return existing.vendorId == device.vendorId &&
            existing.productId == device.productId;
      }
      return existing.name == device.name;
    });
  }

  Future<lib.PrinterDevice?> _scanFirstDevice(
    PrinterType type,
    Duration timeout,
  ) async {
    StreamSubscription<List<lib.PrinterDevice>>? subscription;
    final completer = Completer<lib.PrinterDevice?>();

    subscription = scan(type).listen(
      (devices) {
        if (devices.isNotEmpty && !completer.isCompleted) {
          completer.complete(devices.first);
        }
      },
      onError: (_) {
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );

    final result = await completer.future.timeout(
      timeout,
      onTimeout: () => null,
    );
    await subscription.cancel();
    return result;
  }

  lib.PrinterType _mapPrinterType(PrinterType type) {
    switch (type) {
      case PrinterType.bluetooth:
        return lib.PrinterType.bluetooth;
      case PrinterType.usb:
        return lib.PrinterType.usb;
      case PrinterType.network:
        return lib.PrinterType.network;
    }
  }

  lib.BasePrinterInput _createPrinterInput(PrinterSettings settings) {
    switch (settings.type) {
      case PrinterType.bluetooth:
        final address = settings.macAddress?.trim();
        if (address == null || address.isEmpty) {
          throw Exception('Bluetooth printer address missing');
        }
        return lib.BluetoothPrinterInput(
          address: address,
          name: settings.deviceName,
        );
      case PrinterType.usb:
        final vendorId = settings.vendorId?.trim();
        final productId = settings.productId?.trim();
        if (vendorId == null || vendorId.isEmpty) {
          throw Exception('USB vendor ID missing');
        }
        if (productId == null || productId.isEmpty) {
          throw Exception('USB product ID missing');
        }
        return lib.UsbPrinterInput(
          vendorId: vendorId,
          productId: productId,
          name: settings.deviceName,
        );
      case PrinterType.network:
        final host = settings.host.trim();
        if (host.isEmpty) {
          throw Exception('Printer host missing');
        }
        return lib.TcpPrinterInput(
          ipAddress: host,
          port: settings.port,
        );
    }
  }

  Future<void> _sendBytes(PrinterSettings settings, List<int> bytes) async {
    final type = _mapPrinterType(settings.type);
    final input = _createPrinterInput(settings);
    final connected = await _printerManager.connect(type: type, model: input);
    if (!connected) {
      throw Exception('Failed to connect to printer');
    }
    try {
      final sent = await _printerManager.send(type: type, bytes: bytes);
      if (!sent) {
        throw Exception('Failed to send data to printer');
      }
    } finally {
      await _printerManager.disconnect(type: type, delayMs: 250);
    }
  }

  PosAlign _textAlign(String text) {
    return _arabicRegex.hasMatch(text) ? PosAlign.right : PosAlign.left;
  }

  String _shapeText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;
    if (!_arabicRegex.hasMatch(text)) return text;
    final reshaped = ArabicReshaper().reshape(text);
    final visual = bidi.logicalToVisual(reshaped);
    return String.fromCharCodes(visual);
  }

  Future<img.Image?> _loadLogo(
    String assetPath, {
    int? maxWidthPx,
  }) async {
    try {
      final data = await rootBundle.load(assetPath);
      final decoded = img.decodeImage(data.buffer.asUint8List());
      if (decoded == null) return null;
      final maxWidth = maxWidthPx ?? 0;
      if (maxWidth > 0 && decoded.width > maxWidth) {
        return img.copyResize(decoded, width: maxWidth);
      }
      return decoded;
    } catch (_) {
      return null;
    }
  }

  int _logoTargetWidthPx(PaperSize paper) {
    final paperWidth = paper == PaperSize.mm58 ? 384 : 576;
    return (paperWidth * 0.7).round();
  }
}
