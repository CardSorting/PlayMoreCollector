import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../config/moondream_config.dart';

class MoondreamService {
  static final MoondreamService _instance = MoondreamService._internal();
  factory MoondreamService() => _instance;
  MoondreamService._internal();

  // Get API key from environment variables
  String get _apiKey => dotenv.env['MOONDREAM_API_KEY'] ?? MoondreamConfig.placeholderApiKey;
  static const String _baseUrl = MoondreamConfig.baseUrl;

  /// Extract text from an image using Moondream's OCR capability
  Future<String> extractTextFromImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file does not exist');
      }

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('$_baseUrl${MoondreamConfig.ocrEndpoint}'),
        headers: {
          'Content-Type': 'application/json',
          MoondreamConfig.authHeaderName: _apiKey,
        },
        body: jsonEncode({
          'image': base64Image,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['text'] ?? '';
      } else {
        throw Exception('Moondream API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error extracting text with Moondream: $e');
      return '';
    }
  }

  /// Query the image for specific information about trading cards
  Future<Map<String, String>> parseCardText(String extractedText) async {
    final Map<String, String> cardData = {};
    
    if (extractedText.isEmpty) return cardData;

    final lines = extractedText.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) return cardData;

    // Try to identify card name (usually the first or second line)
    String? cardName;
    for (int i = 0; i < math.min(3, lines.length); i++) {
      final line = lines[i].trim();
      if (line.length > 2 && line.length < 50 && !_isNumeric(line)) {
        cardName = line;
        break;
      }
    }
    if (cardName != null) cardData['name'] = cardName;

    // Look for mana cost (usually contains symbols or numbers)
    for (final line in lines) {
      if (line.contains(RegExp(r'[0-9]+')) && 
          (line.contains('{') || line.contains('}') || line.length < 20)) {
        cardData['manaCost'] = line.trim();
        break;
      }
    }

    // Look for type line (usually contains "Creature", "Instant", "Sorcery", etc.)
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (lowerLine.contains('creature') || 
          lowerLine.contains('instant') || 
          lowerLine.contains('sorcery') ||
          lowerLine.contains('artifact') ||
          lowerLine.contains('enchantment') ||
          lowerLine.contains('planeswalker') ||
          lowerLine.contains('land')) {
        cardData['type'] = line.trim();
        break;
      }
    }

    // Look for power/toughness (format like "2/2" or "3/4")
    for (final line in lines) {
      if (RegExp(r'^\d+/\d+$').hasMatch(line.trim())) {
        final parts = line.trim().split('/');
        if (parts.length == 2) {
          cardData['power'] = parts[0];
          cardData['toughness'] = parts[1];
        }
        break;
      }
    }

    // Look for set information (usually contains set codes or "Set:")
    for (final line in lines) {
      if (line.toLowerCase().contains('set') || 
          RegExp(r'^[A-Z]{2,4}$').hasMatch(line.trim())) {
        cardData['set'] = line.trim();
        break;
      }
    }

    // Look for rarity (Common, Uncommon, Rare, Mythic)
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (lowerLine.contains('common') || 
          lowerLine.contains('uncommon') || 
          lowerLine.contains('rare') ||
          lowerLine.contains('mythic')) {
        cardData['rarity'] = line.trim();
        break;
      }
    }

    // Try to find description text (usually longer text blocks)
    final descriptionLines = <String>[];
    for (final line in lines) {
      if (line.length > 20 && 
          !_isNumeric(line) && 
          !line.toLowerCase().contains('set') &&
          !line.toLowerCase().contains('rarity') &&
          line != cardName) {
        descriptionLines.add(line.trim());
      }
    }
    
    if (descriptionLines.isNotEmpty) {
      cardData['description'] = descriptionLines.join(' ');
    }

    return cardData;
  }

  /// Enhanced card parsing using Moondream's query capability
  Future<Map<String, String>> parseCardWithQuery(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file does not exist');
      }

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Query for card name
      final nameResponse = await _queryImage(base64Image, 'What is the name of this trading card?');
      
      // Query for card type
      final typeResponse = await _queryImage(base64Image, 'What type of card is this? (Creature, Instant, Sorcery, etc.)');
      
      // Query for mana cost
      final manaResponse = await _queryImage(base64Image, 'What is the mana cost of this card?');
      
      // Query for power/toughness if it's a creature
      final powerToughnessResponse = await _queryImage(base64Image, 'What is the power and toughness of this creature? (format: X/Y)');
      
      // Query for set information
      final setResponse = await _queryImage(base64Image, 'What set is this card from?');
      
      // Query for rarity
      final rarityResponse = await _queryImage(base64Image, 'What is the rarity of this card? (Common, Uncommon, Rare, Mythic)');

      final Map<String, String> cardData = {};
      
      if (nameResponse.isNotEmpty) cardData['name'] = nameResponse;
      if (typeResponse.isNotEmpty) cardData['type'] = typeResponse;
      if (manaResponse.isNotEmpty) cardData['manaCost'] = manaResponse;
      if (setResponse.isNotEmpty) cardData['set'] = setResponse;
      if (rarityResponse.isNotEmpty) cardData['rarity'] = rarityResponse;
      
      // Parse power/toughness if present
      if (powerToughnessResponse.isNotEmpty) {
        final match = RegExp(r'(\d+)/(\d+)').firstMatch(powerToughnessResponse);
        if (match != null) {
          cardData['power'] = match.group(1)!;
          cardData['toughness'] = match.group(2)!;
        }
      }

      return cardData;
    } catch (e) {
      print('Error parsing card with Moondream query: $e');
      // Fallback to OCR + text parsing
      final extractedText = await extractTextFromImage(imagePath);
      return await parseCardText(extractedText);
    }
  }

  /// Helper method to query an image with a specific question
  Future<String> _queryImage(String base64Image, String question) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${MoondreamConfig.queryEndpoint}'),
        headers: {
          'Content-Type': 'application/json',
          MoondreamConfig.authHeaderName: _apiKey,
        },
        body: jsonEncode({
          'image': base64Image,
          'question': question,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['answer'] ?? '';
      } else {
        print('Moondream query error: ${response.statusCode} - ${response.body}');
        return '';
      }
    } catch (e) {
      print('Error querying image: $e');
      return '';
    }
  }

  bool _isNumeric(String str) {
    return RegExp(r'^[0-9\s/\-]+$').hasMatch(str);
  }

  /// Dispose method for cleanup (no resources to dispose in Moondream service)
  Future<void> dispose() async {
    // No resources to dispose for HTTP-based service
  }
}
