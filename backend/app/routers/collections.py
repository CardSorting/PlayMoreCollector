from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db
from ..models import Collection, TradingCard
from ..schemas import Collection as CollectionSchema, CollectionCreate, CollectionUpdate, CollectionWithCards
from ..services.card_game_services.card_game_manager import CardGameManager

router = APIRouter(prefix="/collections", tags=["collections"])


@router.get("/", response_model=List[CollectionSchema])
async def get_collections(db: Session = Depends(get_db)):
    """Get all collections"""
    collections = db.query(Collection).all()
    return collections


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
