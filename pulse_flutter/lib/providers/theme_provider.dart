import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  Color _seedColor = Colors.blue;
  
  ThemeMode get themeMode => _themeMode;
  Color get seedColor => _seedColor;

  ThemeData get lightTheme => _generateTheme(Brightness.light);
  ThemeData get darkTheme => _generateTheme(Brightness.dark);

  ThemeProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final themeModeIndex = prefs.getInt('themeMode') ?? 0;
    final seedColorValue = prefs.getInt('seedColor') ?? Colors.blue.value;
    
    _themeMode = ThemeMode.values[themeModeIndex];
    _seedColor = Color(seedColorValue);
    
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
    notifyListeners();
  }

  Future<void> setSeedColor(Color color) async {
    _seedColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('seedColor', color.value);
    notifyListeners();
  }

  ThemeData _generateTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      cardTheme: CardTheme(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: scheme.outlineVariant,
            width: 1,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
    );
  }

  Future<void> extractColorFromImage(ImageProvider imageProvider) async {
    final imageStream = imageProvider.resolve(const ImageConfiguration());
    final completer = Completer<ui.Image>();
    
    imageStream.addListener(
      ImageStreamListener((ImageInfo info, bool _) {
        completer.complete(info.image);
      }),
    );
    
    final image = await completer.future;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    
    if (byteData == null) {
      await setSeedColor(Colors.deepPurple);
      return;
    }
    
    final pixels = byteData.buffer.asUint8List();
    final colorCounts = <int, int>{};
    
    for (var i = 0; i < pixels.length; i += 4) {
      final r = pixels[i];
      final g = pixels[i + 1];
      final b = pixels[i + 2];
      final a = pixels[i + 3];
      
      if (a < 128) continue;
      
      final argb = Hct.fromInt(Color.fromARGB(a, r, g, b).value);
      final quantizedColor = ((argb.hue / 10).round() * 10) << 16 |
                             ((argb.chroma / 10).round() * 10) << 8 |
                             (argb.tone / 10).round() * 10;
      
      colorCounts[quantizedColor] = (colorCounts[quantizedColor] ?? 0) + 1;
    }
    
    if (colorCounts.isEmpty) {
      await setSeedColor(Colors.deepPurple);
      return;
    }
    
    final sortedColors = colorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final dominantQuantized = sortedColors.first.key;
    final hue = ((dominantQuantized >> 16) & 0xFF).toDouble();
    final chroma = ((dominantQuantized >> 8) & 0xFF).toDouble();
    final tone = (dominantQuantized & 0xFF).toDouble();
    
    final dominantHct = Hct.from(hue, chroma, tone);
    final dominantColor = Color(dominantHct.toInt());
    
    await setSeedColor(dominantColor);
  }
}

class Completer<T> {
  T? _value;
  bool _isCompleted = false;
  final List<Function(T)> _callbacks = [];

  bool get isCompleted => _isCompleted;

  Future<T> get future {
    if (_isCompleted) {
      return Future.value(_value as T);
    }
    
    final completerFuture = Future<T>(() async {
      while (!_isCompleted) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      return _value as T;
    });
    
    return completerFuture;
  }

  void complete(T value) {
    if (_isCompleted) return;
    _value = value;
    _isCompleted = true;
    for (final callback in _callbacks) {
      callback(value);
    }
    _callbacks.clear();
  }
}
