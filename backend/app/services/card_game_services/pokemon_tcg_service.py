from typing import Dict, List, Any
from .base_card_game_service import BaseCardGameService


class PokemonTCGService(BaseCardGameService):
    @property
    def game_name(self) -> str:
        return "Pokémon TCG"
    
    @property
    def game_id(self) -> str:
        return "pokemon"
    
    async def parse_card_text(self, extracted_text: str) -> Dict[str, Any]:
        card_data = {}
        lines = [line.strip() for line in extracted_text.split('\n') if line.strip()]
        
        for line in lines:
            # Look for HP (Hit Points)
            if "HP" in line.upper():
                hp_match = line.upper().replace("HP", "").strip()
                if hp_match.isdigit():
                    card_data["hp"] = hp_match
            
            # Look for energy cost
            if any(energy in line for energy in ["Fire", "Water", "Grass", "Lightning", "Psychic", "Fighting", "Darkness", "Metal"]):
                card_data["energyCost"] = line
            
            # Look for retreat cost
            if "Retreat" in line:
                card_data["retreatCost"] = line
        
        return card_data
    
    async def parse_card_with_query(self, image_base64: str) -> Dict[str, Any]:
        return {}
    
    @property
    def card_fields(self) -> List[str]:
        return ["name", "hp", "type", "energyCost", "attack", "retreatCost", "rarity", "set"]
    
    @property
    def rarity_levels(self) -> List[str]:
        return ["Common", "Uncommon", "Rare", "Rare Holo", "Rare Ultra", "Rare Secret"]
    
    @property
    def card_types(self) -> List[str]:
        return ["Pokémon", "Trainer", "Energy"]
    
    def is_card_for_this_game(self, card_data: Dict[str, Any]) -> bool:
        card_type = card_data.get("type", "").lower()
        return any(pokemon_type in card_type for pokemon_type in ["pokémon", "pokemon", "trainer", "energy"])
    
    @property
    def parsing_hints(self) -> List[str]:
        return [
            "Look for HP (Hit Points) values",
            "Check for energy symbols and types",
            "Look for attack names and damage",
            "Find retreat cost information"
        ]
    
    def format_card_data(self, raw_data: Dict[str, Any]) -> Dict[str, Any]:
        formatted = {}
        for key, value in raw_data.items():
            if value:
                formatted[key] = str(value).strip()
        return formatted
    
    @property
    def image_processing_config(self) -> Dict[str, Any]:
        return {
            "preferred_resolution": [600, 840],
            "aspect_ratio": 0.714,
            "crop_tolerance": 0.1
        }
