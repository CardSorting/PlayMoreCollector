import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/card_provider.dart';
import '../models/trading_card.dart';

class EditCardScreen extends StatefulWidget {
  final TradingCard card;

  const EditCardScreen({super.key, required this.card});

  @override
  State<EditCardScreen> createState() => _EditCardScreenState();
}

class _EditCardScreenState extends State<EditCardScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _typeController;
  late TextEditingController _setController;
  late TextEditingController _rarityController;
  late TextEditingController _manaCostController;
  late TextEditingController _powerController;
  late TextEditingController _toughnessController;
  late TextEditingController _descriptionController;
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.card.name);
    _typeController = TextEditingController(text: widget.card.type ?? '');
    _setController = TextEditingController(text: widget.card.set ?? '');
    _rarityController = TextEditingController(text: widget.card.rarity ?? '');
    _manaCostController = TextEditingController(text: widget.card.getGameSpecificField('manaCost') ?? '');
    _powerController = TextEditingController(text: widget.card.getGameSpecificField('power') ?? '');
    _toughnessController = TextEditingController(text: widget.card.getGameSpecificField('toughness') ?? '');
    _descriptionController = TextEditingController(text: widget.card.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _setController.dispose();
    _rarityController.dispose();
    _manaCostController.dispose();
    _powerController.dispose();
    _toughnessController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Card'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveCard,
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSection('Basic Information', [
                _buildTextField(
                  controller: _nameController,
                  label: 'Card Name',
                  isRequired: true,
                ),
                _buildTextField(
                  controller: _typeController,
                  label: 'Type',
                  hint: 'e.g., Creature, Instant, Sorcery',
                ),
                _buildTextField(
                  controller: _setController,
                  label: 'Set',
                  hint: 'e.g., Core Set 2021, Throne of Eldraine',
                ),
                _buildTextField(
                  controller: _rarityController,
                  label: 'Rarity',
                  hint: 'e.g., Common, Uncommon, Rare, Mythic',
                ),
              ]),
              const SizedBox(height: 24),
              _buildSection('Game Stats', [
                _buildTextField(
                  controller: _manaCostController,
                  label: 'Mana Cost',
                  hint: 'e.g., {2}{R}{R}',
                ),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _powerController,
                        label: 'Power',
                        hint: 'e.g., 3',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _toughnessController,
                        label: 'Toughness',
                        hint: 'e.g., 2',
                      ),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 24),
              _buildSection('Description', [
                _buildTextField(
                  controller: _descriptionController,
                  label: 'Description',
                  hint: 'Card text and abilities',
                  maxLines: 5,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool isRequired = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        maxLines: maxLines,
        validator: isRequired
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'This field is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Future<void> _saveCard() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      var updatedCard = widget.card.copyWith(
        name: _nameController.text.trim(),
        type: _typeController.text.trim().isEmpty ? null : _typeController.text.trim(),
        set: _setController.text.trim().isEmpty ? null : _setController.text.trim(),
        rarity: _rarityController.text.trim().isEmpty ? null : _rarityController.text.trim(),
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      );

      // Update game-specific fields
      if (_manaCostController.text.trim().isNotEmpty) {
        updatedCard = updatedCard.setGameSpecificField('manaCost', _manaCostController.text.trim());
      }
      if (_powerController.text.trim().isNotEmpty) {
        updatedCard = updatedCard.setGameSpecificField('power', _powerController.text.trim());
      }
      if (_toughnessController.text.trim().isNotEmpty) {
        updatedCard = updatedCard.setGameSpecificField('toughness', _toughnessController.text.trim());
      }

      await context.read<CardProvider>().updateCard(updatedCard);

      if (mounted) {
        Navigator.pop(context, updatedCard);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Card updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update card: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
