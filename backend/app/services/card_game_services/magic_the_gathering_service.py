from typing import Dict, List, Any
from .base_card_game_service import BaseCardGameService
from ...models import CardGameType


class MagicTheGatheringService(BaseCardGameService):
    @property
    def game_name(self) -> str:
        return "Magic: The Gathering"
    
    @property
    def game_id(self) -> str:
        return "mtg"
    
    async def parse_card_text(self, extracted_text: str) -> Dict[str, Any]:
        # MTG-specific parsing logic
        card_data = {}
        lines = [line.strip() for line in extracted_text.split('\n') if line.strip()]
        
        for line in lines:
            # Look for mana cost with curly braces
            if '{' in line and '}' in line:
                card_data["manaCost"] = line
            
            # Look for power/toughness
            if '/' in line and any(char.isdigit() for char in line):
                parts = line.split('/')
                if len(parts) == 2 and parts[0].strip().isdigit() and parts[1].strip().isdigit():
                    card_data["power"] = parts[0].strip()
                    card_data["toughness"] = parts[1].strip()
            
            # Look for set symbol or set name
            if any(set_code in line.upper() for set_code in ['DOM', 'RNA', 'GRN', 'WAR', 'M20', 'ELD']):
                card_data["set"] = line
        
        return card_data
    
    async def parse_card_with_query(self, image_base64: str) -> Dict[str, Any]:
        # This would integrate with the Moondream service
        # For now, return basic structure
        return {}
    
    @property
    def card_fields(self) -> List[str]:
        return ["name", "manaCost", "type", "power", "toughness", "rarity", "set", "description"]
    
    @property
    def rarity_levels(self) -> List[str]:
        return ["Common", "Uncommon", "Rare", "Mythic Rare"]
    
    @property
    def card_types(self) -> List[str]:
        return [
            "Creature", "Instant", "Sorcery", "Artifact", 
            "Enchantment", "Planeswalker", "Land", "Tribal"
        ]
    
    def is_card_for_this_game(self, card_data: Dict[str, Any]) -> bool:
        # Check for MTG-specific indicators
        mana_cost = card_data.get("manaCost", "")
        card_type = card_data.get("type", "").lower()
        
        return (
            '{' in mana_cost and '}' in mana_cost or
            any(mt in card_type for mt in ["creature", "instant", "sorcery", "artifact", "enchantment", "planeswalker"])
        )
    
    @property
    def parsing_hints(self) -> List[str]:
        return [
            "Look for mana cost symbols in curly braces {2}{R}{G}",
            "Creature cards have power/toughness in format X/Y",
            "Check for set symbols or set codes",
            "Look for rarity symbols or text"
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
            "aspect_ratio": 0.714,  # Standard MTG card ratio
            "crop_tolerance": 0.1
        }
