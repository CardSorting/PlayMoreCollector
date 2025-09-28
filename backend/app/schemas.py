from pydantic import BaseModel
from datetime import datetime
from typing import Optional, List, Dict, Any
from .models import CardGameType


class CollectionBase(BaseModel):
    name: str
    slug: str
    description: Optional[str] = None
    cover_image_path: Optional[str] = None
    preferred_game_type: Optional[CardGameType] = None


class CollectionCreate(CollectionBase):
    pass


class CollectionUpdate(BaseModel):
    name: Optional[str] = None
    slug: Optional[str] = None
    description: Optional[str] = None
    cover_image_path: Optional[str] = None
    preferred_game_type: Optional[CardGameType] = None


class Collection(CollectionBase):
    id: str
    date_created: datetime
    card_count: int = 0
    
    class Config:
        from_attributes = True


class TradingCardBase(BaseModel):
    name: str
    set_name: Optional[str] = None
    rarity: Optional[str] = None
    card_type: Optional[str] = None
    description: Optional[str] = None
    image_path: str
    extracted_text: Optional[str] = None
    game_type: CardGameType = CardGameType.MAGIC_THE_GATHERING
    game_specific_data: Optional[str] = None


class TradingCardCreate(TradingCardBase):
    collection_id: str


class TradingCardUpdate(BaseModel):
    name: Optional[str] = None
    set_name: Optional[str] = None
    rarity: Optional[str] = None
    card_type: Optional[str] = None
    description: Optional[str] = None
    game_specific_data: Optional[str] = None


class TradingCard(TradingCardBase):
    id: str
    date_added: datetime
    collection_id: str
    
    class Config:
        from_attributes = True


class CollectionWithCards(Collection):
    cards: List[TradingCard] = []


class CardGameTypeInfo(BaseModel):
    id: str
    display_name: str
    card_fields: List[str]
    rarity_levels: List[str]
    card_types: List[str]


class CardParseRequest(BaseModel):
    image_base64: str
    preferred_game_type: Optional[CardGameType] = None


class CardParseResponse(BaseModel):
    card_data: Dict[str, Any]
    detected_game_type: CardGameType
    confidence: float
