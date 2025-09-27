import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/trading_card.dart';
import '../models/collection.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    _database ??= await _initDB('play_more_collector.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';
    const integerType = 'INTEGER NOT NULL';

    // Create collections table
    await db.execute('''
      CREATE TABLE collections (
        id $idType,
        name $textType,
        description $textTypeNullable,
        coverImagePath $textTypeNullable,
        dateCreated $integerType,
        cardCount $integerType
      )
    ''');

    // Create cards table
    await db.execute('''
      CREATE TABLE cards (
        id $idType,
        name $textType,
        set $textTypeNullable,
        rarity $textTypeNullable,
        type $textTypeNullable,
        description $textTypeNullable,
        manaCost $textTypeNullable,
        power $textTypeNullable,
        toughness $textTypeNullable,
        imagePath $textType,
        extractedText $textTypeNullable,
        dateAdded $integerType,
        collectionId $textType,
        FOREIGN KEY (collectionId) REFERENCES collections (id)
      )
    ''');
  }

  Future<void> init() async {
    await database;
  }

  // Collection CRUD operations
  Future<String> insertCollection(Collection collection) async {
    final db = await instance.database;
    await db.insert('collections', collection.toMap());
    return collection.id;
  }

  Future<List<Collection>> getAllCollections() async {
    final db = await instance.database;
    final result = await db.query('collections', orderBy: 'dateCreated DESC');
    return result.map((json) => Collection.fromMap(json)).toList();
  }

  Future<Collection?> getCollection(String id) async {
    final db = await instance.database;
    final result = await db.query(
      'collections',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result.isNotEmpty) {
      return Collection.fromMap(result.first);
    }
    return null;
  }

  Future<void> updateCollection(Collection collection) async {
    final db = await instance.database;
    await db.update(
      'collections',
      collection.toMap(),
      where: 'id = ?',
      whereArgs: [collection.id],
    );
  }

  Future<void> deleteCollection(String id) async {
    final db = await instance.database;
    await db.delete('cards', where: 'collectionId = ?', whereArgs: [id]);
    await db.delete('collections', where: 'id = ?', whereArgs: [id]);
  }

  // Card CRUD operations
  Future<String> insertCard(TradingCard card) async {
    final db = await instance.database;
    await db.insert('cards', card.toMap());
    
    // Update collection card count
    await _updateCollectionCardCount(card.collectionId);
    
    return card.id;
  }

  Future<List<TradingCard>> getCardsByCollection(String collectionId) async {
    final db = await instance.database;
    final result = await db.query(
      'cards',
      where: 'collectionId = ?',
      whereArgs: [collectionId],
      orderBy: 'dateAdded DESC',
    );
    return result.map((json) => TradingCard.fromMap(json)).toList();
  }

  Future<TradingCard?> getCard(String id) async {
    final db = await instance.database;
    final result = await db.query(
      'cards',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result.isNotEmpty) {
      return TradingCard.fromMap(result.first);
    }
    return null;
  }

  Future<void> updateCard(TradingCard card) async {
    final db = await instance.database;
    await db.update(
      'cards',
      card.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  Future<void> deleteCard(String id) async {
    final db = await instance.database;
    final card = await getCard(id);
    if (card != null) {
      await db.delete('cards', where: 'id = ?', whereArgs: [id]);
      await _updateCollectionCardCount(card.collectionId);
    }
  }

  Future<void> _updateCollectionCardCount(String collectionId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM cards WHERE collectionId = ?',
      [collectionId],
    );
    
    final count = Sqflite.firstIntValue(result) ?? 0;
    
    await db.update(
      'collections',
      {'cardCount': count},
      where: 'id = ?',
      whereArgs: [collectionId],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
