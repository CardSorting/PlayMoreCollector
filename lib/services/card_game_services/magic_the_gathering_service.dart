import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../moondream_service.dart';
import 'base_card_game_service.dart';

class MagicTheGatheringService extends BaseCardGameService {
  static final MagicTheGatheringService _instance = MagicTheGatheringService._internal();
  factory MagicTheGatheringService() => _instance;
  MagicTheGatheringService._internal();

  final MoondreamService _moondreamService = MoondreamService();

  @override
  String get gameName => 'Magic: The Gathering';

  @override
  String get gameId => 'mtg';

  @override
  List<String> get cardFields => [
    'name',
    'manaCost',
    'type',
    'power',
    'toughness',
    'rarity',
    'set',
    'description',
  ];

  @override
  List<String> get rarityLevels => [
    'Common',
    'Uncommon',
    'Rare',
    'Mythic Rare',
    'Special',
    'Bonus',
  ];

  @override
  List<String> get cardTypes => [
    'Creature',
    'Instant',
    'Sorcery',
    'Artifact',
    'Enchantment',
    'Planeswalker',
    'Land',
    'Tribal',
  ];

  @override
  List<String> get parsingHints => [
    'Look for mana symbols in curly braces like {1}, {R}, {G}, {U}, {B}, {W}',
    'Power and toughness are in format X/Y for creatures',
    'Card types include: Creature, Instant, Sorcery, Artifact, Enchantment, Planeswalker, Land',
    'Rarity is usually: Common, Uncommon, Rare, Mythic Rare',
    'Set symbols are usually small icons or set codes like DOM, WAR, M21',
  ];

  @override
  Map<String, dynamic> get imageProcessingConfig => {
    'preferredAspectRatio': 2.5 / 3.5, // Standard MTG card ratio
    'minResolution': {'width': 400, 'height': 560},
    'focusAreas': ['top', 'center'], // Name and type line are usually at top
  };

  @override
  Future<String> extractTextFromImage(String imagePath) async {
    return await _moondreamService.extractTextFromImage(imagePath);
  }

  @override
  Future<Map<String, String>> parseCardText(String extractedText) async {
    final Map<String, String> cardData = {};
    
    if (extractedText.isEmpty) return cardData;

    final lines = extractedText.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) return cardData;

    // Try to identify card name (usually the first or second line)
    String? cardName;
    for (int i = 0; i < math.min(3, lines.length); i++) {
      final line = lines[i].trim();
      if (line.length > 2 && line.length < 50 && !_isNumeric(line) && !_containsManaSymbols(line)) {
        cardName = line;
        break;
      }
    }
    if (cardName != null) cardData['name'] = cardName;

    // Look for mana cost (contains mana symbols in braces)
    for (final line in lines) {
      if (_containsManaSymbols(line)) {
        cardData['manaCost'] = line.trim();
        break;
      }
    }

    // Look for type line (contains MTG-specific types)
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (cardTypes.any((type) => lowerLine.contains(type.toLowerCase()))) {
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

    // Look for MTG rarity
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (rarityLevels.any((rarity) => lowerLine.contains(rarity.toLowerCase()))) {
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
          line != cardName &&
          !_containsManaSymbols(line)) {
        descriptionLines.add(line.trim());
      }
    }
    
    if (descriptionLines.isNotEmpty) {
      cardData['description'] = descriptionLines.join(' ');
    }

    return cardData;
  }

  @override
  Future<Map<String, String>> parseCardWithQuery(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file does not exist');
      }

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      // MTG-specific queries
      final nameResponse = await _queryImage(base64Image, 'What is the name of this Magic: The Gathering card?');
      
      final typeResponse = await _queryImage(base64Image, 'What type of Magic card is this? (Creature, Instant, Sorcery, Artifact, Enchantment, Planeswalker, Land)');
      
      final manaResponse = await _queryImage(base64Image, 'What is the mana cost of this Magic card? Include mana symbols in curly braces like {1}{R}{G}');
      
      final powerToughnessResponse = await _queryImage(base64Image, 'If this is a creature, what is the power and toughness? (format: X/Y)');
      
      final setResponse = await _queryImage(base64Image, 'What set is this Magic card from? Look for set symbols or set codes');
      
      final rarityResponse = await _queryImage(base64Image, 'What is the rarity of this Magic card? (Common, Uncommon, Rare, Mythic Rare)');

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
      print('Error parsing MTG card with query: $e');
      // Fallback to OCR + text parsing
      final extractedText = await extractTextFromImage(imagePath);
      return await parseCardText(extractedText);
    }
  }

  @override
  bool isCardForThisGame(Map<String, String> cardData) {
    // Check for MTG-specific indicators
    final type = cardData['type']?.toLowerCase() ?? '';
    final manaCost = cardData['manaCost'] ?? '';
    final name = cardData['name']?.toLowerCase() ?? '';
    
    // Check for MTG card types
    final hasMTGType = cardTypes.any((mtgType) => type.contains(mtgType.toLowerCase()));
    
    // Check for mana symbols
    final hasManaSymbols = _containsManaSymbols(manaCost);
    
    // Check for power/toughness (creatures)
    final hasPowerToughness = cardData['power'] != null && cardData['toughness'] != null;
    
    // Check for MTG-specific keywords in name or description
    final description = cardData['description']?.toLowerCase() ?? '';
    final hasMTGKeywords = _containsMTGKeywords(name + ' ' + description);
    
    return hasMTGType || hasManaSymbols || hasPowerToughness || hasMTGKeywords;
  }

  @override
  Map<String, String> formatCardData(Map<String, String> rawData) {
    final formatted = Map<String, String>.from(rawData);
    
    // Format mana cost to be more readable
    if (formatted['manaCost'] != null) {
      formatted['manaCost'] = _formatManaCost(formatted['manaCost']!);
    }
    
    // Format type line
    if (formatted['type'] != null) {
      formatted['type'] = _formatTypeLine(formatted['type']!);
    }
    
    // Format rarity
    if (formatted['rarity'] != null) {
      formatted['rarity'] = _formatRarity(formatted['rarity']!);
    }
    
    return formatted;
  }

  Future<String> _queryImage(String base64Image, String question) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.moondream.ai/v1/query'),
        headers: {
          'Content-Type': 'application/json',
          'X-Moondream-Auth': dotenv.env['MOONDREAM_API_KEY'] ?? '',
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

  bool _containsManaSymbols(String text) {
    return text.contains('{') && text.contains('}') && 
           RegExp(r'\{[0-9RGBWUBCX]+\}').hasMatch(text);
  }

  bool _containsMTGKeywords(String text) {
    final mtgKeywords = [
      'tap', 'untap', 'mana', 'spell', 'permanent', 'stack', 'graveyard',
      'exile', 'library', 'hand', 'battlefield', 'planeswalker', 'artifact',
      'enchantment', 'instant', 'sorcery', 'creature', 'land', 'tribal'
    ];
    
    return mtgKeywords.any((keyword) => text.contains(keyword));
  }

  String _formatManaCost(String manaCost) {
    // Clean up mana cost formatting
    return manaCost.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _formatTypeLine(String type) {
    // Capitalize first letter of each word
    return type.split(' ').map((word) => 
      word.isNotEmpty ? word[0].toUpperCase() + word.substring(1).toLowerCase() : word
    ).join(' ');
  }

  String _formatRarity(String rarity) {
    // Standardize rarity formatting
    final lowerRarity = rarity.toLowerCase();
    if (lowerRarity.contains('mythic')) return 'Mythic Rare';
    if (lowerRarity.contains('rare')) return 'Rare';
    if (lowerRarity.contains('uncommon')) return 'Uncommon';
    if (lowerRarity.contains('common')) return 'Common';
    return rarity;
  }
}
