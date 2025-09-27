import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../moondream_service.dart';
import 'base_card_game_service.dart';

class PokemonTCGService extends BaseCardGameService {
  static final PokemonTCGService _instance = PokemonTCGService._internal();
  factory PokemonTCGService() => _instance;
  PokemonTCGService._internal();

  final MoondreamService _moondreamService = MoondreamService();

  @override
  String get gameName => 'Pokémon TCG';

  @override
  String get gameId => 'pokemon';

  @override
  List<String> get cardFields => [
    'name',
    'hp',
    'type',
    'stage',
    'rarity',
    'set',
    'description',
    'weakness',
    'resistance',
    'retreatCost',
  ];

  @override
  List<String> get rarityLevels => [
    'Common',
    'Uncommon',
    'Rare',
    'Rare Holo',
    'Rare Ultra',
    'Rare Secret',
    'Amazing Rare',
    'Radiant Rare',
  ];

  @override
  List<String> get cardTypes => [
    'Pokémon',
    'Trainer',
    'Energy',
    'Supporter',
    'Stadium',
    'Item',
    'Tool',
    'Special Energy',
  ];

  @override
  List<String> get parsingHints => [
    'Look for HP (Hit Points) values like "HP 120" or "120 HP"',
    'Pokémon types include: Fire, Water, Grass, Electric, Psychic, Fighting, Dark, Steel, Fairy, Dragon',
    'Stage indicators: Basic, Stage 1, Stage 2, BREAK, GX, V, VMAX, VSTAR',
    'Rarity includes: Common, Uncommon, Rare, Rare Holo, Rare Ultra, Rare Secret',
    'Set symbols are usually small icons or set codes like SWSH, EVS, BRS',
    'Look for weakness/resistance symbols and retreat cost',
  ];

  @override
  Map<String, dynamic> get imageProcessingConfig => {
    'preferredAspectRatio': 2.5 / 3.5, // Standard Pokémon card ratio
    'minResolution': {'width': 400, 'height': 560},
    'focusAreas': ['top', 'center'], // Name and HP are usually at top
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
      if (line.length > 2 && line.length < 50 && !_isNumeric(line) && !_containsHP(line)) {
        cardName = line;
        break;
      }
    }
    if (cardName != null) cardData['name'] = cardName;

    // Look for HP (Hit Points)
    for (final line in lines) {
      final hpMatch = RegExp(r'(\d+)\s*HP|HP\s*(\d+)', caseSensitive: false).firstMatch(line);
      if (hpMatch != null) {
        cardData['hp'] = hpMatch.group(1) ?? hpMatch.group(2) ?? '';
        break;
      }
    }

    // Look for Pokémon type (Fire, Water, Grass, etc.)
    for (final line in lines) {
      final pokemonTypes = ['Fire', 'Water', 'Grass', 'Electric', 'Psychic', 'Fighting', 
                           'Dark', 'Steel', 'Fairy', 'Dragon', 'Normal', 'Bug', 'Rock', 'Ground', 'Flying', 'Poison', 'Ghost', 'Ice'];
      for (final type in pokemonTypes) {
        if (line.toLowerCase().contains(type.toLowerCase())) {
          cardData['type'] = type;
          break;
        }
      }
      if (cardData['type'] != null) break;
    }

    // Look for stage (Basic, Stage 1, Stage 2, etc.)
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (lowerLine.contains('basic') || lowerLine.contains('stage 1') || 
          lowerLine.contains('stage 2') || lowerLine.contains('break') ||
          lowerLine.contains('gx') || lowerLine.contains('vmax') || 
          lowerLine.contains('vstar') || lowerLine.contains('v ')) {
        cardData['stage'] = line.trim();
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

    // Look for Pokémon rarity
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (rarityLevels.any((rarity) => lowerLine.contains(rarity.toLowerCase()))) {
        cardData['rarity'] = line.trim();
        break;
      }
    }

    // Look for weakness/resistance/retreat cost
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (lowerLine.contains('weakness')) {
        cardData['weakness'] = line.trim();
      } else if (lowerLine.contains('resistance')) {
        cardData['resistance'] = line.trim();
      } else if (lowerLine.contains('retreat')) {
        cardData['retreatCost'] = line.trim();
      }
    }

    // Try to find description text (usually longer text blocks)
    final descriptionLines = <String>[];
    for (final line in lines) {
      if (line.length > 20 && 
          !_isNumeric(line) && 
          !line.toLowerCase().contains('set') &&
          !line.toLowerCase().contains('rarity') &&
          !line.toLowerCase().contains('hp') &&
          !line.toLowerCase().contains('weakness') &&
          !line.toLowerCase().contains('resistance') &&
          !line.toLowerCase().contains('retreat') &&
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

      // Pokémon TCG-specific queries
      final nameResponse = await _queryImage(base64Image, 'What is the name of this Pokémon card?');
      
      final hpResponse = await _queryImage(base64Image, 'What is the HP (Hit Points) of this Pokémon card?');
      
      final typeResponse = await _queryImage(base64Image, 'What type is this Pokémon card? (Fire, Water, Grass, Electric, Psychic, Fighting, Dark, Steel, Fairy, Dragon, etc.)');
      
      final stageResponse = await _queryImage(base64Image, 'What stage is this Pokémon card? (Basic, Stage 1, Stage 2, BREAK, GX, V, VMAX, VSTAR)');
      
      final setResponse = await _queryImage(base64Image, 'What set is this Pokémon card from? Look for set symbols or set codes');
      
      final rarityResponse = await _queryImage(base64Image, 'What is the rarity of this Pokémon card? (Common, Uncommon, Rare, Rare Holo, Rare Ultra, Rare Secret)');

      final weaknessResponse = await _queryImage(base64Image, 'What is the weakness of this Pokémon card?');
      
      final resistanceResponse = await _queryImage(base64Image, 'What is the resistance of this Pokémon card?');
      
      final retreatResponse = await _queryImage(base64Image, 'What is the retreat cost of this Pokémon card?');

      final Map<String, String> cardData = {};
      
      if (nameResponse.isNotEmpty) cardData['name'] = nameResponse;
      if (hpResponse.isNotEmpty) cardData['hp'] = hpResponse;
      if (typeResponse.isNotEmpty) cardData['type'] = typeResponse;
      if (stageResponse.isNotEmpty) cardData['stage'] = stageResponse;
      if (setResponse.isNotEmpty) cardData['set'] = setResponse;
      if (rarityResponse.isNotEmpty) cardData['rarity'] = rarityResponse;
      if (weaknessResponse.isNotEmpty) cardData['weakness'] = weaknessResponse;
      if (resistanceResponse.isNotEmpty) cardData['resistance'] = resistanceResponse;
      if (retreatResponse.isNotEmpty) cardData['retreatCost'] = retreatResponse;

      return cardData;
    } catch (e) {
      print('Error parsing Pokémon card with query: $e');
      // Fallback to OCR + text parsing
      final extractedText = await extractTextFromImage(imagePath);
      return await parseCardText(extractedText);
    }
  }

  @override
  bool isCardForThisGame(Map<String, String> cardData) {
    // Check for Pokémon TCG-specific indicators
    final name = cardData['name']?.toLowerCase() ?? '';
    final hp = cardData['hp'] ?? '';
    final type = cardData['type']?.toLowerCase() ?? '';
    final stage = cardData['stage']?.toLowerCase() ?? '';
    final description = cardData['description']?.toLowerCase() ?? '';
    
    // Check for HP (unique to Pokémon)
    final hasHP = hp.isNotEmpty;
    
    // Check for Pokémon types
    final pokemonTypes = ['fire', 'water', 'grass', 'electric', 'psychic', 'fighting', 
                         'dark', 'steel', 'fairy', 'dragon', 'normal', 'bug', 'rock', 
                         'ground', 'flying', 'poison', 'ghost', 'ice'];
    final hasPokemonType = pokemonTypes.any((pokemonType) => type.contains(pokemonType));
    
    // Check for Pokémon stages
    final pokemonStages = ['basic', 'stage 1', 'stage 2', 'break', 'gx', 'vmax', 'vstar', 'v '];
    final hasPokemonStage = pokemonStages.any((pokemonStage) => stage.contains(pokemonStage));
    
    // Check for Pokémon-specific keywords
    final hasPokemonKeywords = _containsPokemonKeywords(name + ' ' + description);
    
    return hasHP || hasPokemonType || hasPokemonStage || hasPokemonKeywords;
  }

  @override
  Map<String, String> formatCardData(Map<String, String> rawData) {
    final formatted = Map<String, String>.from(rawData);
    
    // Format HP
    if (formatted['hp'] != null) {
      formatted['hp'] = _formatHP(formatted['hp']!);
    }
    
    // Format type
    if (formatted['type'] != null) {
      formatted['type'] = _formatType(formatted['type']!);
    }
    
    // Format stage
    if (formatted['stage'] != null) {
      formatted['stage'] = _formatStage(formatted['stage']!);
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

  bool _containsHP(String text) {
    return RegExp(r'(\d+)\s*HP|HP\s*(\d+)', caseSensitive: false).hasMatch(text);
  }

  bool _containsPokemonKeywords(String text) {
    final pokemonKeywords = [
      'pokemon', 'pokémon', 'trainer', 'energy', 'supporter', 'stadium', 'item',
      'tool', 'weakness', 'resistance', 'retreat', 'stage', 'basic', 'gx', 'vmax',
      'vstar', 'break', 'evolution', 'attack', 'ability'
    ];
    
    return pokemonKeywords.any((keyword) => text.contains(keyword));
  }

  String _formatHP(String hp) {
    // Clean up HP formatting
    final match = RegExp(r'(\d+)').firstMatch(hp);
    return match?.group(1) ?? hp;
  }

  String _formatType(String type) {
    // Capitalize first letter
    return type.isNotEmpty ? type[0].toUpperCase() + type.substring(1).toLowerCase() : type;
  }

  String _formatStage(String stage) {
    // Standardize stage formatting
    final lowerStage = stage.toLowerCase();
    if (lowerStage.contains('basic')) return 'Basic';
    if (lowerStage.contains('stage 1')) return 'Stage 1';
    if (lowerStage.contains('stage 2')) return 'Stage 2';
    if (lowerStage.contains('break')) return 'BREAK';
    if (lowerStage.contains('gx')) return 'GX';
    if (lowerStage.contains('vmax')) return 'VMAX';
    if (lowerStage.contains('vstar')) return 'VSTAR';
    if (lowerStage.contains('v ')) return 'V';
    return stage;
  }

  String _formatRarity(String rarity) {
    // Standardize rarity formatting
    final lowerRarity = rarity.toLowerCase();
    if (lowerRarity.contains('rare secret')) return 'Rare Secret';
    if (lowerRarity.contains('rare ultra')) return 'Rare Ultra';
    if (lowerRarity.contains('rare holo')) return 'Rare Holo';
    if (lowerRarity.contains('rare')) return 'Rare';
    if (lowerRarity.contains('uncommon')) return 'Uncommon';
    if (lowerRarity.contains('common')) return 'Common';
    return rarity;
  }
}
