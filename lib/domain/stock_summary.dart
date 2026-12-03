import 'package:waste_app/domain/waste.dart';

/// Stock of one waste type.
class StockItem {
  const StockItem({required this.id, required this.name, required this.kg});
  final String id;
  final String name;
  final double kg;
}

/// One slice of the stock composition. [slot] is the categorical colour
/// slot, or null for the folded "Lainnya" group.
class StockSlice {
  const StockSlice({required this.label, required this.kg, this.slot});
  final String label;
  final double kg;
  final int? slot;

  bool get isOther => slot == null;
}

/// Current waste stock, sorted by amount (largest first).
class StockSummary {
  StockSummary(List<StockItem> items)
      : items =
            List.unmodifiable([...items]..sort((a, b) => b.kg.compareTo(a.kg)));

  final List<StockItem> items;

  /// Number of categorical colours available. A 9th type is never given a
  /// generated colour: it folds into "Lainnya".
  static const maxSlots = 8;

  double get totalKg => items.fold(0, (sum, e) => sum + e.kg);
  bool get isEmpty => items.isEmpty || totalKg <= 0;

  /// Colour slot for the item at [rank], or null if it is folded into
  /// "Lainnya".
  int? slotOf(int rank) {
    final named = items.length <= maxSlots ? maxSlots : maxSlots - 1;
    return rank < named ? rank : null;
  }

  /// Slices for composition charts: up to 8 named types, or the top 7 plus
  /// a "Lainnya" slice when there are more.
  List<StockSlice> get composition {
    final slices = <StockSlice>[];
    var otherKg = 0.0;
    for (var i = 0; i < items.length; i++) {
      final slot = slotOf(i);
      if (slot == null) {
        otherKg += items[i].kg;
      } else {
        slices
            .add(StockSlice(label: items[i].name, kg: items[i].kg, slot: slot));
      }
    }
    if (otherKg > 0) slices.add(StockSlice(label: 'Lainnya', kg: otherKg));
    return slices;
  }

  static Future<StockSummary> load() async {
    final waste = Waste();
    final results = await Future.wait([
      waste.getWasteAmounts(),
      waste.getWaste(),
    ]);
    final names = <String, String>{
      for (final t in results[1]) '${t['id']}': '${t['name']}',
    };
    return StockSummary([
      for (final a in results[0])
        StockItem(
          id: '${a['wasteTypeId']}',
          name: names['${a['wasteTypeId']}'] ?? 'Tanpa nama',
          kg: (a['totalAmount'] as num).toDouble(),
        ),
    ]);
  }
}
