import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One herbal plant in the garden. [device] = the sensor board that watches it
/// (null = not connected yet).
///
/// TO ADD A PLANT LATER: add one line to [gardenPlants]. When it gets its own
/// board, set [device] to that board's id (like 'tulsi-01').
class GardenPlant {
  const GardenPlant(this.id, this.nameTa, this.nameEn, {this.device});
  final String id;
  final String nameTa;
  final String nameEn;
  final String? device;
  bool get connected => device != null;
}

/// Herbal plants of a Tamil home garden (Siddha / IKS). Only tulsi has a board
/// today; the others show "not connected yet".
const gardenPlants = [
  GardenPlant('tulsi', 'துளசி', 'Tulsi (holy basil)', device: 'tulsi-01'),
  GardenPlant('karpooravalli', 'கற்பூரவல்லி', 'Karpooravalli (Indian borage)'),
  GardenPlant('kattralai', 'கற்றாழை', 'Aloe vera'),
  GardenPlant('pudhina', 'புதினா', 'Mint'),
  GardenPlant('vallarai', 'வல்லாரை', 'Vallarai (gotu kola)'),
  GardenPlant('vembu', 'வேம்பு', 'Neem'),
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
