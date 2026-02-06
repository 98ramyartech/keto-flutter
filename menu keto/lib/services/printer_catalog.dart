class PrinterModel {
  final String brand;
  final String model;
  final List<String> interfaces;
  final List<int> paperSizes;
  final String notes;

  const PrinterModel({
    required this.brand,
    required this.model,
    required this.interfaces,
    required this.paperSizes,
    required this.notes,
  });
}

class PrinterCatalog {
  PrinterCatalog._();

  static const List<PrinterModel> models = [
    PrinterModel(
      brand: 'Epson',
      model: 'TM-T20 / TM-T20II / TM-T20III',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [80],
      notes: 'ESC/POS thermal receipt printers.',
    ),
    PrinterModel(
      brand: 'Epson',
      model: 'TM-T82 / TM-T88',
      interfaces: ['USB', 'LAN'],
      paperSizes: [80],
      notes: 'Common kitchen/front-desk thermal printers.',
    ),
    PrinterModel(
      brand: 'Star',
      model: 'TSP100 / TSP143',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [80],
      notes: 'High-speed ESC/POS compatible.',
    ),
    PrinterModel(
      brand: 'Bixolon',
      model: 'SRP-350 / SRP-330 / SRP-E300',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [80],
      notes: 'ESC/POS compatible thermal printers.',
    ),
    PrinterModel(
      brand: 'Rongta',
      model: 'RP326 / RP58 / RP80',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [58, 80],
      notes: 'Popular budget thermal printers.',
    ),
    PrinterModel(
      brand: 'Xprinter',
      model: 'XP-Q200 / XP-Q80 / XP-58',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [58, 80],
      notes: 'ESC/POS compatible; use CP864/CP1256 for Arabic.',
    ),
    PrinterModel(
      brand: 'HPRT',
      model: 'TP806 / TP805 / TP809',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [80],
      notes: 'Thermal receipt printers.',
    ),
    PrinterModel(
      brand: 'Sunmi',
      model: 'V1 / V2 / T2 / T2mini',
      interfaces: ['Built-in', 'LAN', 'Bluetooth'],
      paperSizes: [58, 80],
      notes: 'Built-in printers on Sunmi POS devices.',
    ),
    PrinterModel(
      brand: 'Zywell',
      model: 'ZC58 / ZC58V / ZY306',
      interfaces: ['USB', 'Bluetooth'],
      paperSizes: [58],
      notes: 'Compact 58mm thermal printers.',
    ),
    PrinterModel(
      brand: 'Generic',
      model: 'ESC/POS Thermal',
      interfaces: ['USB', 'LAN', 'Bluetooth'],
      paperSizes: [58, 80],
      notes: 'Most thermal receipt printers follow ESC/POS.',
    ),
  ];
}
