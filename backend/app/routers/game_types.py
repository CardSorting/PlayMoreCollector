from fastapi import APIRouter
from typing import List
from ..schemas import CardGameTypeInfo
from ..models import CardGameType
from ..services.card_game_services.card_game_manager import CardGameManager

router = APIRouter(prefix="/game-types", tags=["game-types"])


@router.get("/", response_model=List[CardGameTypeInfo])
async def get_game_types():
    """Get all available card game types with their information"""
    card_game_manager = CardGameManager()
    
    game_types = []
    for game_type in card_game_manager.available_games:
        game_info = card_game_manager.get_game_info(game_type)
        game_types.append(CardGameTypeInfo(
            id=game_info["id"],
            display_name=game_info["name"],
            card_fields=game_info["card_fields"],
            rarity_levels=game_info["rarity_levels"],
            card_types=game_info["card_types"]
        ))
    
    return game_types


@router.get("/{game_type_id}", response_model=CardGameTypeInfo)
async def get_game_type_info(game_type_id: str):
    """Get information about a specific card game type"""
    try:
        game_type = CardGameType(game_type_id)
        card_game_manager = CardGameManager()
        game_info = card_game_manager.get_game_info(game_type)
        
        return CardGameTypeInfo(
            id=game_info["id"],
            display_name=game_info["name"],
            card_fields=game_info["card_fields"],
            rarity_levels=game_info["rarity_levels"],
            card_types=game_info["card_types"]
        )
    except ValueError:
        raise HTTPException(status_code=404, detail="Game type not found")
