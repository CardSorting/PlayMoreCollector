import 'package:uuid/uuid.dart';
import '../services/card_game_services/base_card_game_service.dart';

class TradingCard {
  final String id;
  final String name;
  final String? set;
  final String? rarity;
  final String? type;
  final String? description;
  final String imagePath;
  final String? extractedText;
  final DateTime dateAdded;
  final String collectionId;
  final CardGameType gameType;
  
  // Game-specific fields (stored as JSON string for flexibility)
  final String? gameSpecificData;

  TradingCard({
    String? id,
    required this.name,
    this.set,
    this.rarity,
    this.type,
    this.description,
    required this.imagePath,
    this.extractedText,
    DateTime? dateAdded,
    required this.collectionId,
    this.gameType = CardGameType.magicTheGathering,
    this.gameSpecificData,
  }) : id = id ?? const Uuid().v4(),
       dateAdded = dateAdded ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'set': set,
      'rarity': rarity,
      'type': type,
      'description': description,
      'imagePath': imagePath,
      'extractedText': extractedText,
      'dateAdded': dateAdded.millisecondsSinceEpoch,
      'collectionId': collectionId,
      'gameType': gameType.id,
      'gameSpecificData': gameSpecificData,
    };
  }

  factory TradingCard.fromMap(Map<String, dynamic> map) {
    return TradingCard(
      id: map['id'],
      name: map['name'],
      set: map['set'],
      rarity: map['rarity'],
      type: map['type'],
      description: map['description'],
      imagePath: map['imagePath'],
      extractedText: map['extractedText'],
      dateAdded: DateTime.fromMillisecondsSinceEpoch(map['dateAdded']),
      collectionId: map['collectionId'],
      gameType: CardGameType.fromId(map['gameType'] ?? 'mtg'),
      gameSpecificData: map['gameSpecificData'],
    );
  }

  TradingCard copyWith({
    String? name,
    String? set,
    String? rarity,
    String? type,
    String? description,
    String? imagePath,
    String? extractedText,
    String? collectionId,
    CardGameType? gameType,
    String? gameSpecificData,
  }) {
    return TradingCard(
      id: id,
      name: name ?? this.name,
      set: set ?? this.set,
      rarity: rarity ?? this.rarity,
      type: type ?? this.type,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      extractedText: extractedText ?? this.extractedText,
      dateAdded: dateAdded,
      collectionId: collectionId ?? this.collectionId,
      gameType: gameType ?? this.gameType,
      gameSpecificData: gameSpecificData ?? this.gameSpecificData,
    );
  }

  /// Get game-specific field value
  String? getGameSpecificField(String fieldName) {
    if (gameSpecificData == null) return null;
    
    try {
      final data = Map<String, dynamic>.from(
        Uri.splitQueryString(gameSpecificData!)
      );
      return data[fieldName];
    } catch (e) {
      return null;
    }
  }

  /// Set game-specific field value
  TradingCard setGameSpecificField(String fieldName, String value) {
    final currentData = <String, String>{};
    
    if (gameSpecificData != null) {
      try {
        currentData.addAll(
          Uri.splitQueryString(gameSpecificData!)
        );
      } catch (e) {
        // If parsing fails, start with empty map
      }
    }
    
    currentData[fieldName] = value;
    final newGameSpecificData = Uri(queryParameters: currentData).query;
    
    return copyWith(gameSpecificData: newGameSpecificData);
  }

  /// Get all game-specific fields as a map
  Map<String, String> getGameSpecificFields() {
    if (gameSpecificData == null) return {};
    
    try {
      return Uri.splitQueryString(gameSpecificData!);
    } catch (e) {
      return {};
    }
  }
}
