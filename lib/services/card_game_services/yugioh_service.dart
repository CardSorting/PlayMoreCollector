import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../moondream_service.dart';
import 'base_card_game_service.dart';

class YuGiOhService extends BaseCardGameService {
  static final YuGiOhService _instance = YuGiOhService._internal();
  factory YuGiOhService() => _instance;
  YuGiOhService._internal();

  final MoondreamService _moondreamService = MoondreamService();

  @override
  String get gameName => 'Yu-Gi-Oh!';

  @override
  String get gameId => 'yugioh';

  @override
  List<String> get cardFields => [
    'name',
    'level',
    'attribute',
    'type',
    'atk',
    'def',
    'rarity',
    'set',
    'description',
    'archetype',
  ];

  @override
  List<String> get rarityLevels => [
    'Common',
    'Rare',
    'Super Rare',
    'Ultra Rare',
    'Secret Rare',
    'Ultimate Rare',
    'Ghost Rare',
    'Platinum Rare',
    'Gold Rare',
    'Prismatic Secret Rare',
  ];

  @override
  List<String> get cardTypes => [
    'Monster',
    'Spell',
    'Trap',
    'Effect Monster',
    'Normal Monster',
    'Fusion Monster',
    'Synchro Monster',
    'Xyz Monster',
    'Pendulum Monster',
    'Link Monster',
    'Ritual Monster',
    'Tuner Monster',
    'Gemini Monster',
    'Spirit Monster',
    'Toon Monster',
    'Union Monster',
    'Flip Monster',
    'Normal Spell',
    'Quick-Play Spell',
    'Continuous Spell',
    'Equip Spell',
    'Field Spell',
    'Ritual Spell',
    'Normal Trap',
    'Counter Trap',
    'Continuous Trap',
  ];

  @override
  List<String> get parsingHints => [
    'Look for Level/Rank values like "Level 4" or "Rank 8"',
    'Attributes include: DARK, LIGHT, FIRE, WATER, EARTH, WIND, DIVINE',
    'Monster types include: Dragon, Warrior, Spellcaster, Fiend, etc.',
    'ATK/DEF values are in format like "ATK 2500 / DEF 2000"',
    'Rarity includes: Common, Rare, Super Rare, Ultra Rare, Secret Rare',
    'Set codes are usually like LOB, MRD, SRL, PSV, etc.',
    'Look for archetype names in brackets like [Blue-Eyes]',
  ];

  @override
  Map<String, dynamic> get imageProcessingConfig => {
    'preferredAspectRatio': 2.5 / 3.5, // Standard Yu-Gi-Oh! card ratio
    'minResolution': {'width': 400, 'height': 560},
    'focusAreas': ['top', 'center'], // Name and stats are usually at top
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
      if (line.length > 2 && line.length < 50 && !_isNumeric(line) && !_containsLevel(line)) {
        cardName = line;
        break;
      }
    }
    if (cardName != null) cardData['name'] = cardName;

    // Look for Level/Rank
    for (final line in lines) {
      final levelMatch = RegExp(r'(Level|Rank)\s*(\d+)', caseSensitive: false).firstMatch(line);
      if (levelMatch != null) {
        cardData['level'] = '${levelMatch.group(1)} ${levelMatch.group(2)}';
        break;
      }
    }

    // Look for Attribute (DARK, LIGHT, FIRE, etc.)
    for (final line in lines) {
      final attributes = ['DARK', 'LIGHT', 'FIRE', 'WATER', 'EARTH', 'WIND', 'DIVINE'];
      for (final attribute in attributes) {
        if (line.toUpperCase().contains(attribute)) {
          cardData['attribute'] = attribute;
          break;
        }
      }
      if (cardData['attribute'] != null) break;
    }

    // Look for card type
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (cardTypes.any((type) => lowerLine.contains(type.toLowerCase()))) {
        cardData['type'] = line.trim();
        break;
      }
    }

    // Look for ATK/DEF values
    for (final line in lines) {
      final atkDefMatch = RegExp(r'ATK\s*(\d+)\s*/\s*DEF\s*(\d+)', caseSensitive: false).firstMatch(line);
      if (atkDefMatch != null) {
        cardData['atk'] = atkDefMatch.group(1) ?? '';
        cardData['def'] = atkDefMatch.group(2) ?? '';
        break;
      }
    }

    // Look for set information
    for (final line in lines) {
      if (line.toLowerCase().contains('set') || 
          RegExp(r'^[A-Z]{2,4}$').hasMatch(line.trim())) {
        cardData['set'] = line.trim();
        break;
      }
    }

    // Look for Yu-Gi-Oh! rarity
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (rarityLevels.any((rarity) => lowerLine.contains(rarity.toLowerCase()))) {
        cardData['rarity'] = line.trim();
        break;
      }
    }

    // Look for archetype (usually in brackets)
    for (final line in lines) {
      final archetypeMatch = RegExp(r'\[([^\]]+)\]').firstMatch(line);
      if (archetypeMatch != null) {
        cardData['archetype'] = archetypeMatch.group(1) ?? '';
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
          !line.toLowerCase().contains('atk') &&
          !line.toLowerCase().contains('def') &&
          !line.toLowerCase().contains('level') &&
          !line.toLowerCase().contains('rank') &&
          !line.contains('[') &&
          line != cardName) {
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

      // Yu-Gi-Oh!-specific queries
      final nameResponse = await _queryImage(base64Image, 'What is the name of this Yu-Gi-Oh! card?');
      
      final levelResponse = await _queryImage(base64Image, 'What is the Level or Rank of this Yu-Gi-Oh! monster card? (e.g., Level 4, Rank 8)');
      
      final attributeResponse = await _queryImage(base64Image, 'What is the Attribute of this Yu-Gi-Oh! card? (DARK, LIGHT, FIRE, WATER, EARTH, WIND, DIVINE)');
      
      final typeResponse = await _queryImage(base64Image, 'What type of Yu-Gi-Oh! card is this? (Monster, Spell, Trap, Effect Monster, Fusion Monster, etc.)');
      
      final atkDefResponse = await _queryImage(base64Image, 'What are the ATK and DEF values of this Yu-Gi-Oh! monster? (format: ATK 2500 / DEF 2000)');
      
      final setResponse = await _queryImage(base64Image, 'What set is this Yu-Gi-Oh! card from? Look for set codes like LOB, MRD, SRL');
      
      final rarityResponse = await _queryImage(base64Image, 'What is the rarity of this Yu-Gi-Oh! card? (Common, Rare, Super Rare, Ultra Rare, Secret Rare)');

      final archetypeResponse = await _queryImage(base64Image, 'What archetype does this Yu-Gi-Oh! card belong to? Look for names in brackets like [Blue-Eyes]');

      final Map<String, String> cardData = {};
      
      if (nameResponse.isNotEmpty) cardData['name'] = nameResponse;
      if (levelResponse.isNotEmpty) cardData['level'] = levelResponse;
      if (attributeResponse.isNotEmpty) cardData['attribute'] = attributeResponse;
      if (typeResponse.isNotEmpty) cardData['type'] = typeResponse;
      if (setResponse.isNotEmpty) cardData['set'] = setResponse;
      if (rarityResponse.isNotEmpty) cardData['rarity'] = rarityResponse;
      if (archetypeResponse.isNotEmpty) cardData['archetype'] = archetypeResponse;
      
      // Parse ATK/DEF if present
      if (atkDefResponse.isNotEmpty) {
        final atkDefMatch = RegExp(r'ATK\s*(\d+)\s*/\s*DEF\s*(\d+)', caseSensitive: false).firstMatch(atkDefResponse);
        if (atkDefMatch != null) {
          cardData['atk'] = atkDefMatch.group(1) ?? '';
          cardData['def'] = atkDefMatch.group(2) ?? '';
        }
      }

      return cardData;
    } catch (e) {
      print('Error parsing Yu-Gi-Oh! card with query: $e');
      // Fallback to OCR + text parsing
      final extractedText = await extractTextFromImage(imagePath);
      return await parseCardText(extractedText);
    }
  }

  @override
  bool isCardForThisGame(Map<String, String> cardData) {
    // Check for Yu-Gi-Oh!-specific indicators
    final name = cardData['name']?.toLowerCase() ?? '';
    final level = cardData['level']?.toLowerCase() ?? '';
    final attribute = cardData['attribute']?.toUpperCase() ?? '';
    final type = cardData['type']?.toLowerCase() ?? '';
    final atk = cardData['atk'] ?? '';
    final def = cardData['def'] ?? '';
    final description = cardData['description']?.toLowerCase() ?? '';
    
    // Check for Level/Rank (unique to Yu-Gi-Oh!)
    final hasLevel = level.contains('level') || level.contains('rank');
    
    // Check for Yu-Gi-Oh! attributes
    final yugiohAttributes = ['DARK', 'LIGHT', 'FIRE', 'WATER', 'EARTH', 'WIND', 'DIVINE'];
    final hasYugiohAttribute = yugiohAttributes.contains(attribute);
    
    // Check for ATK/DEF values
    final hasAtkDef = atk.isNotEmpty && def.isNotEmpty;
    
    // Check for Yu-Gi-Oh! card types
    final yugiohTypes = ['monster', 'spell', 'trap', 'fusion', 'synchro', 'xyz', 'pendulum', 'link', 'ritual'];
    final hasYugiohType = yugiohTypes.any((yugiohType) => type.contains(yugiohType));
    
    // Check for Yu-Gi-Oh!-specific keywords
    final hasYugiohKeywords = _containsYuGiOhKeywords(name + ' ' + description);
    
    return hasLevel || hasYugiohAttribute || hasAtkDef || hasYugiohType || hasYugiohKeywords;
  }

  @override
  Map<String, String> formatCardData(Map<String, String> rawData) {
    final formatted = Map<String, String>.from(rawData);
    
    // Format level
    if (formatted['level'] != null) {
      formatted['level'] = _formatLevel(formatted['level']!);
    }
    
    // Format attribute
    if (formatted['attribute'] != null) {
      formatted['attribute'] = _formatAttribute(formatted['attribute']!);
    }
    
    // Format type
    if (formatted['type'] != null) {
      formatted['type'] = _formatType(formatted['type']!);
    }
    
    // Format ATK/DEF
    if (formatted['atk'] != null && formatted['def'] != null) {
      formatted['atk'] = _formatAtkDef(formatted['atk']!);
      formatted['def'] = _formatAtkDef(formatted['def']!);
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

  bool _containsLevel(String text) {
    return RegExp(r'(Level|Rank)\s*\d+', caseSensitive: false).hasMatch(text);
  }

  bool _containsYuGiOhKeywords(String text) {
    final yugiohKeywords = [
      'yu-gi-oh', 'yugioh', 'duel', 'monster', 'spell', 'trap', 'fusion', 'synchro',
      'xyz', 'pendulum', 'link', 'ritual', 'tuner', 'gemini', 'spirit', 'toon',
      'union', 'flip', 'atk', 'def', 'level', 'rank', 'attribute', 'archetype',
      'extra deck', 'main deck', 'side deck', 'banlist', 'forbidden', 'limited'
    ];
    
    return yugiohKeywords.any((keyword) => text.contains(keyword));
  }

  String _formatLevel(String level) {
    // Standardize level formatting
    final lowerLevel = level.toLowerCase();
    if (lowerLevel.contains('level')) {
      final match = RegExp(r'level\s*(\d+)', caseSensitive: false).firstMatch(level);
      return match != null ? 'Level ${match.group(1)}' : level;
    } else if (lowerLevel.contains('rank')) {
      final match = RegExp(r'rank\s*(\d+)', caseSensitive: false).firstMatch(level);
      return match != null ? 'Rank ${match.group(1)}' : level;
    }
    return level;
  }

  String _formatAttribute(String attribute) {
    // Standardize attribute formatting
    return attribute.toUpperCase();
  }

  String _formatType(String type) {
    // Capitalize first letter of each word
    return type.split(' ').map((word) => 
      word.isNotEmpty ? word[0].toUpperCase() + word.substring(1).toLowerCase() : word
    ).join(' ');
  }

  String _formatAtkDef(String value) {
    // Clean up ATK/DEF formatting
    final match = RegExp(r'(\d+)').firstMatch(value);
    return match?.group(1) ?? value;
  }

  String _formatRarity(String rarity) {
    // Standardize rarity formatting
    final lowerRarity = rarity.toLowerCase();
    if (lowerRarity.contains('secret rare')) return 'Secret Rare';
    if (lowerRarity.contains('ultra rare')) return 'Ultra Rare';
    if (lowerRarity.contains('super rare')) return 'Super Rare';
    if (lowerRarity.contains('rare')) return 'Rare';
    if (lowerRarity.contains('common')) return 'Common';
    return rarity;
  }
}
