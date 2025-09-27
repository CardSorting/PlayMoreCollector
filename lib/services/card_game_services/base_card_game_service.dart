
/// Base interface for card game-specific services
/// Each card game (MTG, Pokemon, Yu-Gi-Oh!, etc.) should implement this interface
abstract class BaseCardGameService {
  /// The name of the card game this service handles
  String get gameName;
  
  /// The unique identifier for this card game
  String get gameId;
  
  /// Extract text from an image using OCR
  Future<String> extractTextFromImage(String imagePath);
  
  /// Parse card information from extracted text
  Future<Map<String, String>> parseCardText(String extractedText);
  
  /// Parse card information using AI queries (more accurate)
  Future<Map<String, String>> parseCardWithQuery(String imagePath);
  
  /// Get game-specific card fields that should be displayed
  List<String> get cardFields;
  
  /// Get game-specific rarity levels
  List<String> get rarityLevels;
  
  /// Get game-specific card types
  List<String> get cardTypes;
  
  /// Validate if a card belongs to this game based on extracted data
  bool isCardForThisGame(Map<String, String> cardData);
  
  /// Get game-specific parsing hints for AI queries
  List<String> get parsingHints;
  
  /// Format card data for display
  Map<String, String> formatCardData(Map<String, String> rawData);
  
  /// Get game-specific image processing requirements
  Map<String, dynamic> get imageProcessingConfig;
}

/// Card game types enum
enum CardGameType {
  magicTheGathering('mtg', 'Magic: The Gathering'),
  pokemon('pokemon', 'Pokémon TCG'),
  yugioh('yugioh', 'Yu-Gi-Oh!'),
  other('other', 'Other');

  const CardGameType(this.id, this.displayName);
  
  final String id;
  final String displayName;
  
  static CardGameType fromId(String id) {
    return CardGameType.values.firstWhere(
      (type) => type.id == id,
      orElse: () => CardGameType.other,
    );
  }
}
