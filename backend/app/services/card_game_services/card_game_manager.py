from typing import Dict, List, Any, Optional
from .base_card_game_service import BaseCardGameService
from .magic_the_gathering_service import MagicTheGatheringService
from .pokemon_tcg_service import PokemonTCGService
from ...models import CardGameType


class CardGameManager:
    """Manages different card game services and provides unified interface"""
    
    def __init__(self):
        self._services: Dict[str, BaseCardGameService] = {
            "mtg": MagicTheGatheringService(),
            "pokemon": PokemonTCGService(),
            # Add more services as needed
        }
    
    @property
    def available_games(self) -> List[CardGameType]:
        """Get list of available card game types"""
        return [CardGameType.MAGIC_THE_GATHERING, CardGameType.POKEMON, CardGameType.YUGIOH, CardGameType.OTHER]
    
    def get_service(self, game_type: CardGameType) -> BaseCardGameService:
        """Get service for specific game type"""
        service_key = game_type.value
        return self._services.get(service_key, self._services["mtg"])  # Default to MTG
    
    async def parse_card(self, image_base64: str, preferred_game: Optional[CardGameType] = None) -> Dict[str, Any]:
        """Parse card using the best available service"""
        if preferred_game:
            service = self.get_service(preferred_game)
            return await service.parse_card_with_query(image_base64)
        
        # Try to detect game type automatically
        # For now, default to MTG service
        service = self.get_service(CardGameType.MAGIC_THE_GATHERING)
        return await service.parse_card_with_query(image_base64)
    
    def detect_card_game(self, card_data: Dict[str, Any]) -> CardGameType:
        """Detect card game type based on parsed data"""
        # Check each service to see if the card belongs to that game
        for game_type, service in self._services.items():
            if service.is_card_for_this_game(card_data):
                return CardGameType(game_type)
        
        # Default to MTG if no specific match
        return CardGameType.MAGIC_THE_GATHERING
    
    def get_game_info(self, game_type: CardGameType) -> Dict[str, Any]:
        """Get information about a specific card game"""
        service = self.get_service(game_type)
        return {
            "id": service.game_id,
            "name": service.game_name,
            "card_fields": service.card_fields,
            "rarity_levels": service.rarity_levels,
            "card_types": service.card_types,
            "parsing_hints": service.parsing_hints
        }
