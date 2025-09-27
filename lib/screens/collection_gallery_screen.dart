import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/card_provider.dart';
import '../models/collection.dart';
import 'camera_screen.dart';
import 'card_detail_screen.dart';

class CollectionGalleryScreen extends StatefulWidget {
  final Collection collection;

  const CollectionGalleryScreen({super.key, required this.collection});

  @override
  State<CollectionGalleryScreen> createState() => _CollectionGalleryScreenState();
}

class _CollectionGalleryScreenState extends State<CollectionGalleryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CardProvider>().loadCardsForCollection(widget.collection.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.collection.name),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: () => _navigateToCamera(),
          ),
        ],
      ),
      body: Consumer<CardProvider>(
        builder: (context, cardProvider, child) {
          if (cardProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (cardProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    cardProvider.error!,
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      cardProvider.clearError();
                      cardProvider.loadCardsForCollection(widget.collection.id);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (cardProvider.currentCards.isEmpty) {
            return _buildEmptyState(context);
          }

          return _buildCardsGrid(context, cardProvider);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToCamera(),
        child: const Icon(Icons.camera_alt),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.credit_card_outlined,
            size: 120,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 24),
          Text(
            'No Cards Yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Start adding cards to your "${widget.collection.name}" collection',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _navigateToCamera(),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Add First Card'),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsGrid(BuildContext context, CardProvider cardProvider) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.7,
      ),
      itemCount: cardProvider.currentCards.length,
      itemBuilder: (context, index) {
        final card = cardProvider.currentCards[index];
        return _buildCardTile(context, card);
      },
    );
  }

  Widget _buildCardTile(BuildContext context, card) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _navigateToCardDetail(context, card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Container(
                width: double.infinity,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: card.imagePath.isNotEmpty
                    ? Image.file(
                        File(card.imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildDefaultCardImage(context);
                        },
                      )
                    : _buildDefaultCardImage(context),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.name,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (card.type != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        card.type!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (card.manaCost != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        card.manaCost!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (card.power != null && card.toughness != null)
                          Text(
                            '${card.power}/${card.toughness}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 16),
                          onPressed: () => _showDeleteCardDialog(context, card),
                          tooltip: 'Delete Card',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultCardImage(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.credit_card_outlined,
        size: 48,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }

  void _navigateToCamera() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(collectionId: widget.collection.id),
      ),
    );
  }

  void _navigateToCardDetail(BuildContext context, card) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CardDetailScreen(card: card),
      ),
    );
  }

  void _showDeleteCardDialog(BuildContext context, card) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Card'),
        content: Text('Are you sure you want to delete "${card.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<CardProvider>().deleteCard(card.id, widget.collection.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
