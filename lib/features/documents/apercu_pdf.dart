import 'dart:typed_data';

import 'package:printing/printing.dart';

typedef Rasteriseur = Future<List<Uint8List>> Function(Uint8List pdf);

/// Transforme un PDF en images PNG pour l'aperçu. Remplaçable dans les tests,
/// où le moteur du navigateur n'existe pas.
Rasteriseur rasteriserPdf = _parPrinting;

Future<List<Uint8List>> _parPrinting(Uint8List pdf) async {
  final pages = <Uint8List>[];
  await for (final page in Printing.raster(pdf, dpi: 144)) {
    pages.add(await page.toPng());
  }
  return pages;
}
