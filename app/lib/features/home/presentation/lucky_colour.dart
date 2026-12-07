import 'package:material_ui/material_ui.dart';

/// Colour for a lucky-colour name, Marathi or English, or null when the name is
/// not one we know (a swatch is only a hint; the name is always shown too).
Color? luckyColourFor(String name) => _known[name.trim().toLowerCase()];

const Map<String, Color> _known = {
  // English
  'orange': Color(0xFFF57C00),
  'saffron': Color(0xFFFF9933),
  'white': Color(0xFFFFFFFF),
  'red': Color(0xFFD32F2F),
  'green': Color(0xFF388E3C),
  'yellow': Color(0xFFFBC02D),
  'pink': Color(0xFFEC407A),
  'blue': Color(0xFF1976D2),
  'purple': Color(0xFF7B1FA2),
  'violet': Color(0xFF7B1FA2),
  'black': Color(0xFF212121),
  'brown': Color(0xFF6D4C41),
  'gold': Color(0xFFD4A017),
  'golden': Color(0xFFD4A017),
  'grey': Color(0xFF9E9E9E),
  'gray': Color(0xFF9E9E9E),
  'maroon': Color(0xFF800000),
  'cream': Color(0xFFFFF3D6),
  'sky blue': Color(0xFF4FC3F7), 'light blue': Color(0xFF4FC3F7),
  // Marathi
  'केशरी': Color(0xFFFF9933),
  'भगवा': Color(0xFFFF9933),
  'नारंगी': Color(0xFFF57C00),
  'पांढरा': Color(0xFFFFFFFF),
  'पांढरी': Color(0xFFFFFFFF),
  'लाल': Color(0xFFD32F2F),
  'हिरवा': Color(0xFF388E3C),
  'हिरवी': Color(0xFF388E3C),
  'पिवळा': Color(0xFFFBC02D),
  'पिवळी': Color(0xFFFBC02D),
  'गुलाबी': Color(0xFFEC407A),
  'निळा': Color(0xFF1976D2),
  'निळी': Color(0xFF1976D2),
  'जांभळा': Color(0xFF7B1FA2),
  'जांभळी': Color(0xFF7B1FA2),
  'काळा': Color(0xFF212121),
  'काळी': Color(0xFF212121),
  'तपकिरी': Color(0xFF6D4C41),
  'सोनेरी': Color(0xFFD4A017),
  'राखाडी': Color(0xFF9E9E9E),
  'मरून': Color(0xFF800000),
  'आकाशी': Color(0xFF4FC3F7),
};
