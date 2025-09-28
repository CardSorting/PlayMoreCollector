from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db
from ..models import Collection, TradingCard, CardGameType
from ..schemas import Collection as CollectionSchema, CollectionCreate, CollectionUpdate, CollectionWithCards
from ..services.card_game_services.card_game_manager import CardGameManager

router = APIRouter(prefix="/collections", tags=["collections"])


def get_or_create_collection_for_game_type(game_type: CardGameType, db: Session) -> Collection:
    """Get existing collection for game type or create a new one"""
    # Check if collection already exists for this game type
    existing_collection = db.query(Collection).filter(
        Collection.preferred_game_type == game_type
    ).first()
    
    if existing_collection:
        return existing_collection
    
    # Create new collection for this game type
    game_type_names = {
        CardGameType.MAGIC_THE_GATHERING: "Magic: The Gathering Collection",
        CardGameType.POKEMON: "Pokémon Collection",
        CardGameType.YUGIOH: "Yu-Gi-Oh! Collection",
        CardGameType.OTHER: "Other Cards Collection"
    }
    
    # Generate slug based on game type
    game_type_slugs = {
        CardGameType.MAGIC_THE_GATHERING: "magic-the-gathering",
        CardGameType.POKEMON: "pokemon",
        CardGameType.YUGIOH: "yugioh",
        CardGameType.OTHER: "other-cards"
    }
    
    new_collection = Collection(
        name=game_type_names.get(game_type, f"{game_type.value.title()} Collection"),
        slug=game_type_slugs.get(game_type, game_type.value),
        description=f"Automatically created collection for {game_type_names.get(game_type, game_type.value)} cards",
        preferred_game_type=game_type,
        card_count=0
    )
    
    db.add(new_collection)
    db.commit()
    db.refresh(new_collection)
    return new_collection


@router.get("/", response_model=List[CollectionSchema])
async def get_collections(db: Session = Depends(get_db)):
    """Get all collections"""
    collections = db.query(Collection).all()
    return collections


@router.get("/slug/{slug}", response_model=CollectionWithCards)
async def get_collection_by_slug(slug: str, db: Session = Depends(get_db)):
    """Get a specific collection by slug with its cards"""
    collection = db.query(Collection).filter(Collection.slug == slug).first()
    if not collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    return collection


@router.get("/{collection_id}", response_model=CollectionWithCards)
async def get_collection(collection_id: str, db: Session = Depends(get_db)):
    """Get a specific collection with its cards"""
    collection = db.query(Collection).filter(Collection.id == collection_id).first()
    if not collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    return collection


@router.post("/", response_model=CollectionSchema)
async def create_collection(collection: CollectionCreate, db: Session = Depends(get_db)):
    """Create a new collection"""
    db_collection = Collection(**collection.dict())
    db.add(db_collection)
    db.commit()
    db.refresh(db_collection)
    return db_collection


@router.put("/{collection_id}", response_model=CollectionSchema)
async def update_collection(
    collection_id: str, 
    collection_update: CollectionUpdate, 
    db: Session = Depends(get_db)
):
    """Update a collection"""
    db_collection = db.query(Collection).filter(Collection.id == collection_id).first()
    if not db_collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    
    update_data = collection_update.dict(exclude_unset=True)
    for field, value in update_data.items():
        setattr(db_collection, field, value)
    
    db.commit()
    db.refresh(db_collection)
    return db_collection


@router.delete("/{collection_id}")
async def delete_collection(collection_id: str, db: Session = Depends(get_db)):
    """Delete a collection and all its cards"""
    db_collection = db.query(Collection).filter(Collection.id == collection_id).first()
    if not db_collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    
    db.delete(db_collection)
    db.commit()
    return {"message": "Collection deleted successfully"}


@router.get("/slug/{slug}/cards", response_model=List[dict])
async def get_collection_cards_by_slug(slug: str, db: Session = Depends(get_db)):
    """Get all cards in a collection by slug"""
    collection = db.query(Collection).filter(Collection.slug == slug).first()
    if not collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    
    cards = db.query(TradingCard).filter(TradingCard.collection_id == collection.id).all()
    return [
        {
            "id": card.id,
            "name": card.name,
            "set_name": card.set_name,
            "rarity": card.rarity,
            "card_type": card.card_type,
            "description": card.description,
            "image_path": card.image_path,
            "date_added": card.date_added,
            "game_type": card.game_type.value
        }
        for card in cards
    ]


@router.get("/{collection_id}/cards", response_model=List[dict])
async def get_collection_cards(collection_id: str, db: Session = Depends(get_db)):
    """Get all cards in a collection"""
    cards = db.query(TradingCard).filter(TradingCard.collection_id == collection_id).all()
    return [
        {
            "id": card.id,
            "name": card.name,
            "set_name": card.set_name,
            "rarity": card.rarity,
            "card_type": card.card_type,
            "description": card.description,
            "image_path": card.image_path,
            "date_added": card.date_added,
            "game_type": card.game_type.value
        }
        for card in cards
    ]
