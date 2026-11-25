import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One herbal plant in the garden. [device] = the sensor board that watches it
/// (null = not connected yet).
///
/// TO ADD A PLANT LATER: add one line to [gardenPlants]. When it gets its own
/// board, set [device] to that board's id (like 'tulsi-01').
class GardenPlant {
  const GardenPlant(this.id, this.nameTa, this.nameEn, {this.device, this.care = const [], this.source});
  final String id;
  final String nameTa;
  final String nameEn;
  final String? device;

  /// Basic care facts, (Tamil, English), ONLY from the [source] page.
  final List<(String, String)> care;
  final String? source;
  bool get connected => device != null;
}

/// Herbal plants of a Tamil home garden (Siddha / IKS). Only tulsi has a board
/// today; the others show "not connected yet".
const gardenPlants = [
  GardenPlant(
    'tulsi',
    'துளசி',
    'Tulsi (holy basil)',
    device: 'tulsi-01',
    source: 'TNAU Agritech (tulsi); CIMAP (temperature)',
    care: [
      ('சிறந்த வெப்பநிலை 22 முதல் 28 டிகிரி செல்சியஸ்', 'Best range 22 to 28 °C (CIMAP)'),
      (
        'முதல் மாதம் வாரம் இருமுறை தண்ணீர், பிறகு வாரம் ஒருமுறை',
        'Water twice a week for the first month, then weekly',
      ),
      (
        'முதல் அறுவடை 90 நாட்களில், பிறகு 75 நாட்களுக்கு ஒருமுறை',
        'First harvest at 90 days, then every 75 days',
      ),
      ('பூச்சிக்கு வேம்பு சார்ந்த இயற்கை கரைசல்', 'Pests: neem-based formulations'),
    ],
  ),
  GardenPlant(
    'karpooravalli',
    'கற்பூரவல்லி',
    'Karpooravalli (Indian borage)',
    source: 'TNAU Agritech has no page for this plant yet',
  ),
  GardenPlant(
    'kattralai',
    'கற்றாழை',
    'Aloe vera',
    source: 'TNAU Agritech (aloe)',
    care: [
      ('25 முதல் 40 டிகிரி செல்சியஸ் வெப்பத்தில் நன்கு வளரும்', 'Grows in regions of 25 to 40 °C'),
      (
        'நன்கு வடியும் செம்மண் அல்லது வண்டல் மண் (pH 7.0 முதல் 8.5)',
        'Well-drained laterite to loamy soil, pH 7.0 to 8.5',
      ),
      (
        'பெரும்பாலும் மழையே போதும்; கோடையில் 4 முதல் 5 முறை பாசனம்',
        'Mainly rainfed; 4 to 5 irrigations in summer',
      ),
      ('நட்ட 6 முதல் 7 மாதங்களில் அறுவடை', 'Harvest 6 to 7 months after planting'),
      ('தண்ணீர் தேங்கினால் அழுகும்; நல்ல வடிகால் தேவை', 'Rots in waterlogging; needs good drainage'),
    ],
  ),
  GardenPlant(
    'pudhina',
    'புதினா',
    'Mint',
    source: 'TNAU Agritech (mint)',
    care: [
      (
        'நன்கு வடியும், இயற்கை உரம் நிறைந்த வண்டல் மண் (pH 6.5 முதல் 7.0)',
        'Well-drained loamy soil rich in organic matter, pH 6.5 to 7.0',
      ),
      ('வாரத்தில் இரண்டு முறை தண்ணீர்', 'Irrigate twice a week'),
      ('வேர்விட்ட தண்டுத் துண்டுகளை ஜூன், ஜூலையில் நடலாம்', 'Plant rooted stem cuttings in June to July'),
      (
        'முதல் அறுவடை சுமார் 5 மாதங்களில், பிறகு 3 மாதத்திற்கு ஒருமுறை',
        'First cut about 5 months after planting, then every 3 months',
      ),
    ],
  ),
];

/// Which plant the owner is looking at (kept on the phone).
class PlantChoice extends ValueNotifier<String> {
  PlantChoice({this.persist = true}) : super(gardenPlants.first.id);
  static final instance = PlantChoice();
  static const _key = 'selected_plant';
  final bool persist;

  GardenPlant get plant => gardenPlants.firstWhere((p) => p.id == value, orElse: () => gardenPlants.first);

  Future<void> load() async {
    if (!persist) return;
    try {
      final id = (await SharedPreferences.getInstance()).getString(_key);
      if (id != null && gardenPlants.any((p) => p.id == id)) value = id;
    } catch (_) {}
  }

  Future<void> pick(String id) async {
    value = id;
    if (!persist) return;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, id);
    } catch (_) {}
  }
}
