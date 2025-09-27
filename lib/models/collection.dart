import 'package:uuid/uuid.dart';
import '../services/card_game_services/base_card_game_service.dart';

class Collection {
  final String id;
  final String name;
  final String? description;
  final String? coverImagePath;
  final DateTime dateCreated;
  final int cardCount;
  final CardGameType? preferredGameType;

  Collection({
    String? id,
    required this.name,
    this.description,
    this.coverImagePath,
    DateTime? dateCreated,
    this.cardCount = 0,
    this.preferredGameType,
  }) : id = id ?? const Uuid().v4(),
       dateCreated = dateCreated ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'coverImagePath': coverImagePath,
      'dateCreated': dateCreated.millisecondsSinceEpoch,
      'cardCount': cardCount,
      'preferredGameType': preferredGameType?.id,
    };
  }

  factory Collection.fromMap(Map<String, dynamic> map) {
    return Collection(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      coverImagePath: map['coverImagePath'],
      dateCreated: DateTime.fromMillisecondsSinceEpoch(map['dateCreated']),
      cardCount: map['cardCount'] ?? 0,
      preferredGameType: map['preferredGameType'] != null 
          ? CardGameType.fromId(map['preferredGameType'])
          : null,
    );
  }

  Collection copyWith({
    String? name,
    String? description,
    String? coverImagePath,
    int? cardCount,
    CardGameType? preferredGameType,
  }) {
    return Collection(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverImagePath: coverImagePath ?? this.coverImagePath,
      dateCreated: dateCreated,
      cardCount: cardCount ?? this.cardCount,
      preferredGameType: preferredGameType ?? this.preferredGameType,
    );
  }
}
