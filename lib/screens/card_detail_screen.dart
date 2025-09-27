import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/card_provider.dart';
import '../models/trading_card.dart';
import '../services/card_game_services/base_card_game_service.dart';
import 'edit_card_screen.dart';

class CardDetailScreen extends StatefulWidget {
  final TradingCard card;

  const CardDetailScreen({super.key, required this.card});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  late TradingCard _currentCard;

  @override
  void initState() {
    super.initState();
    _currentCard = widget.card;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentCard.name),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _navigateToEditCard(),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _showDeleteDialog(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCardImage(),
            const SizedBox(height: 24),
            _buildCardInfo(),
            const SizedBox(height: 24),
            if (_currentCard.extractedText != null && _currentCard.extractedText!.isNotEmpty)
              _buildExtractedText(),
          ],
        ),
      ),
    );
  }

  Widget _buildCardImage() {
    return Center(
      child: Container(
        width: double.infinity,
        height: 400,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _currentCard.imagePath.isNotEmpty
              ? Image.file(
                  File(_currentCard.imagePath),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultCardImage();
                  },
                )
              : _buildDefaultCardImage(),
        ),
      ),
    );
  }

  Widget _buildDefaultCardImage() {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.credit_card_outlined,
        size: 120,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }

  Widget _buildCardInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Card Information',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Name', _currentCard.name),
            if (_currentCard.type != null)
              _buildInfoRow('Type', _currentCard.type!),
            if (_currentCard.set != null)
              _buildInfoRow('Set', _currentCard.set!),
            if (_currentCard.rarity != null)
              _buildInfoRow('Rarity', _currentCard.rarity!),
            // Display game-specific fields
            ..._buildGameSpecificFields(),
            if (_currentCard.description != null && _currentCard.description!.isNotEmpty)
              _buildInfoRow('Description', _currentCard.description!, isMultiline: true),
            _buildInfoRow('Date Added', _formatDate(_currentCard.dateAdded)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isMultiline = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: isMultiline ? null : 1,
            overflow: isMultiline ? null : TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildExtractedText() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Extracted Text',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _currentCard.extractedText!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _navigateToEditCard() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditCardScreen(card: _currentCard),
      ),
    );

    if (result != null && result is TradingCard) {
      setState(() {
        _currentCard = result;
      });
    }
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Card'),
        content: Text('Are you sure you want to delete "${_currentCard.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<CardProvider>().deleteCard(_currentCard.id, _currentCard.collectionId);
              Navigator.pop(context); // Go back to collection
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGameSpecificFields() {
    final fields = <Widget>[];
    final gameSpecificData = _currentCard.getGameSpecificFields();
    
    // Add game-specific fields based on the card's game type
    switch (_currentCard.gameType) {
      case CardGameType.magicTheGathering:
        if (gameSpecificData['manaCost'] != null) {
          fields.add(_buildInfoRow('Mana Cost', gameSpecificData['manaCost']!));
        }
        if (gameSpecificData['power'] != null && gameSpecificData['toughness'] != null) {
          fields.add(_buildInfoRow('Power/Toughness', '${gameSpecificData['power']}/${gameSpecificData['toughness']}'));
        }
        break;
      case CardGameType.pokemon:
        if (gameSpecificData['hp'] != null) {
          fields.add(_buildInfoRow('HP', gameSpecificData['hp']!));
        }
        if (gameSpecificData['stage'] != null) {
          fields.add(_buildInfoRow('Stage', gameSpecificData['stage']!));
        }
        if (gameSpecificData['weakness'] != null) {
          fields.add(_buildInfoRow('Weakness', gameSpecificData['weakness']!));
        }
        if (gameSpecificData['resistance'] != null) {
          fields.add(_buildInfoRow('Resistance', gameSpecificData['resistance']!));
        }
        if (gameSpecificData['retreatCost'] != null) {
          fields.add(_buildInfoRow('Retreat Cost', gameSpecificData['retreatCost']!));
        }
        break;
      case CardGameType.yugioh:
        if (gameSpecificData['level'] != null) {
          fields.add(_buildInfoRow('Level', gameSpecificData['level']!));
        }
        if (gameSpecificData['attribute'] != null) {
          fields.add(_buildInfoRow('Attribute', gameSpecificData['attribute']!));
        }
        if (gameSpecificData['atk'] != null && gameSpecificData['def'] != null) {
          fields.add(_buildInfoRow('ATK/DEF', '${gameSpecificData['atk']}/${gameSpecificData['def']}'));
        }
        if (gameSpecificData['archetype'] != null) {
          fields.add(_buildInfoRow('Archetype', gameSpecificData['archetype']!));
        }
        break;
      case CardGameType.other:
        // For other games, show all available fields
        for (final entry in gameSpecificData.entries) {
          if (entry.value.isNotEmpty) {
            fields.add(_buildInfoRow(entry.key, entry.value));
          }
        }
        break;
    }
    
    return fields;
  }
}
