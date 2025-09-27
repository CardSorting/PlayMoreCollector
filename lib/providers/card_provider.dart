import 'package:flutter/material.dart';
import '../models/trading_card.dart';
import '../models/collection.dart';
import '../services/database_service.dart';
import '../services/card_game_services/card_game_manager.dart';
import '../services/card_game_services/base_card_game_service.dart';

class CardProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService.instance;
  final CardGameManager _cardGameManager = CardGameManager();

  List<Collection> _collections = [];
  List<TradingCard> _currentCards = [];
  bool _isLoading = false;
  String? _error;

  List<Collection> get collections => _collections;
  List<TradingCard> get currentCards => _currentCards;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadCollections() async {
    _setLoading(true);
    try {
      _collections = await _databaseService.getAllCollections();
      _error = null;
    } catch (e) {
      _error = 'Failed to load collections: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadCardsForCollection(String collectionId) async {
    _setLoading(true);
    try {
      _currentCards = await _databaseService.getCardsByCollection(collectionId);
      _error = null;
    } catch (e) {
      _error = 'Failed to load cards: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String> createCollection(String name, {String? description, CardGameType? preferredGameType}) async {
    _setLoading(true);
    try {
      final collection = Collection(
        name: name,
        description: description,
        preferredGameType: preferredGameType,
      );
      final id = await _databaseService.insertCollection(collection);
      await loadCollections();
      _error = null;
      return id;
    } catch (e) {
      _error = 'Failed to create collection: $e';
      return '';
    } finally {
      _setLoading(false);
    }
  }

  Future<String> addCardFromImage(String imagePath, String collectionId, {CardGameType? preferredGameType}) async {
    _setLoading(true);
    try {
      // Get collection to check for preferred game type
      final collection = await _databaseService.getCollection(collectionId);
      final gameType = preferredGameType ?? collection?.preferredGameType;
      
      // Parse card using the appropriate game service
      final cardData = await _cardGameManager.parseCard(imagePath, preferredGame: gameType);
      
      // Detect the actual game type if not specified
      final detectedGameType = gameType ?? _cardGameManager.detectCardGame(cardData);
      
      // Get the appropriate service for formatting
      final service = _cardGameManager.getService(detectedGameType);
      final formattedData = service.formatCardData(cardData);
      
      // Create card with extracted data
      final card = TradingCard(
        name: formattedData['name'] ?? 'Unknown Card',
        set: formattedData['set'],
        rarity: formattedData['rarity'],
        type: formattedData['type'],
        description: formattedData['description'],
        imagePath: imagePath,
        extractedText: formattedData.toString(),
        collectionId: collectionId,
        gameType: detectedGameType,
        gameSpecificData: _encodeGameSpecificData(formattedData, detectedGameType),
      );

      final id = await _databaseService.insertCard(card);
      await loadCardsForCollection(collectionId);
      _error = null;
      return id;
    } catch (e) {
      _error = 'Failed to add card: $e';
      return '';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateCard(TradingCard card) async {
    _setLoading(true);
    try {
      await _databaseService.updateCard(card);
      await loadCardsForCollection(card.collectionId);
      _error = null;
    } catch (e) {
      _error = 'Failed to update card: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteCard(String cardId, String collectionId) async {
    _setLoading(true);
    try {
      await _databaseService.deleteCard(cardId);
      await loadCardsForCollection(collectionId);
      _error = null;
    } catch (e) {
      _error = 'Failed to delete card: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteCollection(String collectionId) async {
    _setLoading(true);
    try {
      await _databaseService.deleteCollection(collectionId);
      await loadCollections();
      _error = null;
    } catch (e) {
      _error = 'Failed to delete collection: $e';
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Get available card game types for UI
  List<CardGameType> get availableGameTypes => _cardGameManager.availableGames;

  /// Get card game manager for advanced operations
  CardGameManager get cardGameManager => _cardGameManager;

  /// Encode game-specific data as a query string
  String _encodeGameSpecificData(Map<String, String> cardData, CardGameType gameType) {
    final service = _cardGameManager.getService(gameType);
    final gameFields = service.cardFields;
    
    final gameSpecificData = <String, String>{};
    for (final field in gameFields) {
      if (cardData.containsKey(field) && cardData[field] != null) {
        gameSpecificData[field] = cardData[field]!;
      }
    }
    
    return Uri(queryParameters: gameSpecificData).query;
  }
}
