import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://auocjrjxauoeyrbrmxhy.supabase.co';
const supabasePublishableKey = 'sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ';

const cubaBlue = Color(0xFF123B70);
const cubaBlueDeep = Color(0xFF0D2D55);
const cubaRed = Color(0xFFD62839);
const cubaPaper = Color(0xFFF5F7FA);
const storeMediaBucket = 'cubared-store-media';

final supabase = Supabase.instance.client;
final ValueNotifier<ThemeMode> cubaThemeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

const cubaProvinces = <String>[
  'Pinar del Río','Artemisa','La Habana','Mayabeque','Matanzas',
  'Villa Clara','Cienfuegos','Sancti Spíritus','Ciego de Ávila',
  'Camagüey','Las Tunas','Holguín','Granma','Santiago de Cuba',
  'Guantánamo','Isla de la Juventud',
];

String publicImageUrl(String? path) {
  if (path == null || path.isEmpty) return '';
  return supabase.storage.from(storeMediaBucket).getPublicUrl(path);
}
