from abc import ABC, abstractmethod
from typing import Dict, List, Any
from ...models import CardGameType


class BaseCardGameService(ABC):
    """Base interface for card game-specific services"""
    
    @property
    @abstractmethod
    def game_name(self) -> str:
        """The name of the card game this service handles"""
        pass
    
    @property
    @abstractmethod
    def game_id(self) -> str:
        """The unique identifier for this card game"""
        pass
    
    @abstractmethod
    async def parse_card_text(self, extracted_text: str) -> Dict[str, Any]:
        """Parse card information from extracted text"""
        pass
    
    @abstractmethod
    async def parse_card_with_query(self, image_base64: str) -> Dict[str, Any]:
        """Parse card information using AI queries (more accurate)"""
        pass
    
    @property
    @abstractmethod
    def card_fields(self) -> List[str]:
        """Get game-specific card fields that should be displayed"""
        pass
    
    @property
    @abstractmethod
    def rarity_levels(self) -> List[str]:
        """Get game-specific rarity levels"""
        pass
    
    @property
    @abstractmethod
    def card_types(self) -> List[str]:
        """Get game-specific card types"""
        pass
    
    @abstractmethod
    def is_card_for_this_game(self, card_data: Dict[str, Any]) -> bool:
        """Validate if a card belongs to this game based on extracted data"""
        pass
    
    @property
    @abstractmethod
    def parsing_hints(self) -> List[str]:
        """Get game-specific parsing hints for AI queries"""
        pass
    
    @abstractmethod
    def format_card_data(self, raw_data: Dict[str, Any]) -> Dict[str, Any]:
        """Format card data for display"""
        pass
    
    @property
    @abstractmethod
    def image_processing_config(self) -> Dict[str, Any]:
        """Get game-specific image processing requirements"""
        pass
