from fastapi import APIRouter, Depends, HTTPException, UploadFile, File
from sqlalchemy.orm import Session
from typing import List
import base64
import os
from ..database import get_db
from ..models import Collection, TradingCard
from ..schemas import TradingCard as TradingCardSchema, TradingCardCreate, TradingCardUpdate, CardParseRequest, CardParseResponse
from ..services.moondream_service import MoondreamService
from ..services.card_game_services.card_game_manager import CardGameManager
from ..config import settings

router = APIRouter(prefix="/cards", tags=["cards"])

# Create uploads directory if it doesn't exist
UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)


@router.get("/", response_model=List[TradingCardSchema])
async def get_cards(db: Session = Depends(get_db)):
    """Get all cards"""
    cards = db.query(TradingCard).all()
    return cards


@router.get("/{card_id}", response_model=TradingCardSchema)
async def get_card(card_id: str, db: Session = Depends(get_db)):
    """Get a specific card"""
    card = db.query(TradingCard).filter(TradingCard.id == card_id).first()
    if not card:
        raise HTTPException(status_code=404, detail="Card not found")
    return card


@router.post("/", response_model=TradingCardSchema)
async def create_card(card: TradingCardCreate, db: Session = Depends(get_db)):
    """Create a new card"""
    # Verify collection exists
    collection = db.query(Collection).filter(Collection.id == card.collection_id).first()
    if not collection:
        raise HTTPException(status_code=404, detail="Collection not found")
    
    db_card = TradingCard(**card.dict())
    db.add(db_card)
    db.commit()
    db.refresh(db_card)
    
    # Update collection card count
    collection.card_count = db.query(TradingCard).filter(TradingCard.collection_id == card.collection_id).count()
    db.commit()
    
    return db_card


@router.put("/{card_id}", response_model=TradingCardSchema)
async def update_card(
    card_id: str, 
    card_update: TradingCardUpdate, 
    db: Session = Depends(get_db)
):
    """Update a card"""
    db_card = db.query(TradingCard).filter(TradingCard.id == card_id).first()
    if not db_card:
        raise HTTPException(status_code=404, detail="Card not found")
    
    update_data = card_update.dict(exclude_unset=True)
    for field, value in update_data.items():
        setattr(db_card, field, value)
    
    db.commit()
    db.refresh(db_card)
    return db_card


@router.delete("/{card_id}")
async def delete_card(card_id: str, db: Session = Depends(get_db)):
    """Delete a card"""
    db_card = db.query(TradingCard).filter(TradingCard.id == card_id).first()
    if not db_card:
        raise HTTPException(status_code=404, detail="Card not found")
    
    collection_id = db_card.collection_id
    db.delete(db_card)
    db.commit()
    
    # Update collection card count
    collection = db.query(Collection).filter(Collection.id == collection_id).first()
    if collection:
        collection.card_count = db.query(TradingCard).filter(TradingCard.collection_id == collection_id).count()
        db.commit()
    
    return {"message": "Card deleted successfully"}


@router.post("/upload")
async def upload_card_image(file: UploadFile = File(...)):
    """Upload a card image"""
    if not file.content_type.startswith('image/'):
        raise HTTPException(status_code=400, detail="File must be an image")
    
    # Save file
    file_path = os.path.join(UPLOAD_DIR, file.filename)
    with open(file_path, "wb") as buffer:
        content = await file.read()
        buffer.write(content)
    
    return {"file_path": file_path, "filename": file.filename}


@router.post("/parse", response_model=CardParseResponse)
async def parse_card_from_image(request: CardParseRequest, db: Session = Depends(get_db)):
    """Parse card information from an uploaded image"""
    # Verify collection exists (only if collection_id is provided)
    if request.collection_id:
        collection = db.query(Collection).filter(Collection.id == request.collection_id).first()
        if not collection:
            raise HTTPException(status_code=404, detail="Collection not found")
    
    # Initialize services
    moondream_service = MoondreamService()
    card_game_manager = CardGameManager()
    
    try:
        # Parse card using AI
        card_data = await moondream_service.parse_card_with_query(request.image_base64)
        
        # Detect game type if not specified
        detected_game_type = request.preferred_game_type or card_game_manager.detect_card_game(card_data)
        
        # Get service for formatting
        service = card_game_manager.get_service(detected_game_type)
        formatted_data = service.format_card_data(card_data)
        
        return CardParseResponse(
            card_data=formatted_data,
            detected_game_type=detected_game_type,
            confidence=0.8  # Placeholder confidence score
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error parsing card: {str(e)}")


@router.post("/upload-and-parse", response_model=CardParseResponse)
async def upload_and_parse_card(
    file: UploadFile = File(...),
    collection_id: str = None,
    db: Session = Depends(get_db)
):
    """Upload image and parse card information"""
    if not file.content_type.startswith('image/'):
        raise HTTPException(status_code=400, detail="File must be an image")
    
    # Verify collection exists
    if collection_id:
        collection = db.query(Collection).filter(Collection.id == collection_id).first()
        if not collection:
            raise HTTPException(status_code=404, detail="Collection not found")
    
    # Read and encode image
    content = await file.read()
    image_base64 = base64.b64encode(content).decode('utf-8')
    
    # Create parse request
    parse_request = CardParseRequest(
        image_base64=image_base64,
        collection_id=collection_id or ""
    )
    
    # Parse the card
    return await parse_card_from_image(parse_request, db)
