from sqlalchemy import Column, String, DateTime, Integer, Text, ForeignKey, Enum
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from enum import Enum as PyEnum
import uuid


Base = declarative_base()


class CardGameType(PyEnum):
    MAGIC_THE_GATHERING = "mtg"
    POKEMON = "pokemon"
    YUGIOH = "yugioh"
    OTHER = "other"


class Collection(Base):
    __tablename__ = "collections"
    
    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String, nullable=False)
    slug = Column(String, nullable=False, unique=True)
    description = Column(Text, nullable=True)
    cover_image_path = Column(String, nullable=True)
    date_created = Column(DateTime(timezone=True), server_default=func.now())
    card_count = Column(Integer, default=0)
    preferred_game_type = Column(Enum(CardGameType), nullable=True)
    
    # Relationship
    cards = relationship("TradingCard", back_populates="collection", cascade="all, delete-orphan")


class TradingCard(Base):
    __tablename__ = "trading_cards"
    
    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String, nullable=False)
    set_name = Column(String, nullable=True)
    rarity = Column(String, nullable=True)
    card_type = Column(String, nullable=True)
    description = Column(Text, nullable=True)
    image_path = Column(String, nullable=False)
    extracted_text = Column(Text, nullable=True)
    date_added = Column(DateTime(timezone=True), server_default=func.now())
    collection_id = Column(String, ForeignKey("collections.id"), nullable=False)
    game_type = Column(Enum(CardGameType), default=CardGameType.MAGIC_THE_GATHERING)
    game_specific_data = Column(Text, nullable=True)  # JSON string for flexibility
    
    # Relationship
    collection = relationship("Collection", back_populates="cards")
