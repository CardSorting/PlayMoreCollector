import 'base_card_game_service.dart';
import 'magic_the_gathering_service.dart';
import 'pokemon_tcg_service.dart';
import 'yugioh_service.dart';

/// Manager class for handling different card game services
/// Provides a unified interface to access game-specific services
class CardGameManager {
  static final CardGameManager _instance = CardGameManager._internal();
  factory CardGameManager() => _instance;
  CardGameManager._internal();

  // Available card game services
  final Map<CardGameType, BaseCardGameService> _services = {
    CardGameType.magicTheGathering: MagicTheGatheringService(),
    CardGameType.pokemon: PokemonTCGService(),
    CardGameType.yugioh: YuGiOhService(),
  };

  /// Get a service for a specific card game
  BaseCardGameService getService(CardGameType gameType) {
    return _services[gameType] ?? _services[CardGameType.other]!;
  }

  /// Get all available card game types
  List<CardGameType> get availableGames => _services.keys.toList();

  /// Get all available card game services
  List<BaseCardGameService> get availableServices => _services.values.toList();

  /// Detect which card game a card belongs to based on extracted data
  CardGameType detectCardGame(Map<String, String> cardData) {
    // Try each service to see which one recognizes the card
    for (final entry in _services.entries) {
      if (entry.value.isCardForThisGame(cardData)) {
        return entry.key;
      }
    }
    
    // Default to Magic: The Gathering if no specific game is detected
    return CardGameType.magicTheGathering;
  }

  /// Get the best service for parsing a card based on multiple attempts
  Future<CardGameType> detectCardGameFromImage(String imagePath) async {
    final results = <CardGameType, int>{};
    
    // Try each service and count how many fields they can extract
    for (final entry in _services.entries) {
      try {
        final cardData = await entry.value.parseCardWithQuery(imagePath);
        final fieldCount = cardData.values.where((value) => value.isNotEmpty).length;
        results[entry.key] = fieldCount;
      } catch (e) {
        print('Error testing ${entry.key.displayName}: $e');
        results[entry.key] = 0;
      }
    }
    
    // Return the service that extracted the most fields
    if (results.isNotEmpty) {
      final bestGame = results.entries.reduce((a, b) => a.value > b.value ? a : b);
      return bestGame.key;
    }
    
    return CardGameType.magicTheGathering; // Default fallback
  }

  /// Get game-specific parsing hints for all available games
  Map<CardGameType, List<String>> getAllParsingHints() {
    final hints = <CardGameType, List<String>>{};
    for (final entry in _services.entries) {
      hints[entry.key] = entry.value.parsingHints;
    }
    return hints;
  }

  /// Get all card fields supported by all games
  Map<CardGameType, List<String>> getAllCardFields() {
    final fields = <CardGameType, List<String>>{};
    for (final entry in _services.entries) {
      fields[entry.key] = entry.value.cardFields;
    }
    return fields;
  }

  /// Get all rarity levels for all games
  Map<CardGameType, List<String>> getAllRarityLevels() {
    final rarities = <CardGameType, List<String>>{};
    for (final entry in _services.entries) {
      rarities[entry.key] = entry.value.rarityLevels;
    }
    return rarities;
  }

  /// Get all card types for all games
  Map<CardGameType, List<String>> getAllCardTypes() {
    final types = <CardGameType, List<String>>{};
    for (final entry in _services.entries) {
      types[entry.key] = entry.value.cardTypes;
    }
    return types;
  }

  /// Parse a card using the most appropriate service
  Future<Map<String, String>> parseCard(String imagePath, {CardGameType? preferredGame}) async {
    CardGameType gameType;
    
    if (preferredGame != null) {
      gameType = preferredGame;
    } else {
      // Auto-detect the best game for this card
      gameType = await detectCardGameFromImage(imagePath);
    }
    
    final service = getService(gameType);
    final cardData = await service.parseCardWithQuery(imagePath);
    
    // Format the data using the game-specific formatter
    return service.formatCardData(cardData);
  }

  /// Get a summary of all available games and their capabilities
  Map<String, dynamic> getGamesSummary() {
    final summary = <String, dynamic>{};
    
    for (final entry in _services.entries) {
      final gameType = entry.key;
      final service = entry.value;
      
      summary[gameType.id] = {
        'name': gameType.displayName,
        'id': gameType.id,
        'fields': service.cardFields,
        'rarities': service.rarityLevels,
        'types': service.cardTypes,
        'hints': service.parsingHints,
        'imageConfig': service.imageProcessingConfig,
      };
    }
    
    return summary;
  }

  /// Validate if a card game type is supported
  bool isGameSupported(CardGameType gameType) {
    return _services.containsKey(gameType);
  }

  /// Get the number of supported games
  int get supportedGamesCount => _services.length;

  /// Get game display information for UI
  List<Map<String, String>> getGamesForUI() {
    return _services.keys.map((gameType) => {
      'id': gameType.id,
      'name': gameType.displayName,
      'description': _getGameDescription(gameType),
    }).toList();
  }

  String _getGameDescription(CardGameType gameType) {
    switch (gameType) {
      case CardGameType.magicTheGathering:
        return 'The original trading card game with mana costs, creatures, and spells';
      case CardGameType.pokemon:
        return 'Collect and battle with Pokémon cards featuring HP, types, and evolutions';
      case CardGameType.yugioh:
        return 'Duel with monsters, spells, and traps in the Yu-Gi-Oh! universe';
      case CardGameType.other:
        return 'Generic card game support';
    }
  }
}
