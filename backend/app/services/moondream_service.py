import httpx
import base64
import json
import re
from typing import Dict, Any
from ..config import settings


class MoondreamService:
    def __init__(self):
        self.api_key = settings.moondream_api_key
        self.base_url = settings.moondream_base_url
        
    async def extract_text_from_image(self, image_base64: str) -> str:
        """Extract text from an image using Moondream's OCR capability."""
        try:
            async with httpx.AsyncClient() as client:
                response = await client.post(
                    f"{self.base_url}/ocr",
                    headers={
                        "Content-Type": "application/json",
                        "Authorization": f"Bearer {self.api_key}"
                    },
                    json={"image": image_base64},
                    timeout=30.0
                )
                
                if response.status_code == 200:
                    data = response.json()
                    return data.get("text", "")
                else:
                    raise Exception(f"Moondream API error: {response.status_code} - {response.text}")
                    
        except Exception as e:
            print(f"Error extracting text with Moondream: {e}")
            return ""
    
    async def parse_card_with_query(self, image_base64: str) -> Dict[str, Any]:
        """Parse card information using Moondream's query capability."""
        try:
            async with httpx.AsyncClient() as client:
                # Query for card name
                name_response = await self._query_image(
                    image_base64, 
                    "What is the name of this trading card?"
                )
                
                # Query for card type
                type_response = await self._query_image(
                    image_base64, 
                    "What type of card is this? (Creature, Instant, Sorcery, etc.)"
                )
                
                # Query for mana cost
                mana_response = await self._query_image(
                    image_base64, 
                    "What is the mana cost of this card?"
                )
                
                # Query for power/toughness if it's a creature
                power_toughness_response = await self._query_image(
                    image_base64, 
                    "What is the power and toughness of this creature? (format: X/Y)"
                )
                
                # Query for set information
                set_response = await self._query_image(
                    image_base64, 
                    "What set is this card from?"
                )
                
                # Query for rarity
                rarity_response = await self._query_image(
                    image_base64, 
                    "What is the rarity of this card? (Common, Uncommon, Rare, Mythic)"
                )
                
                card_data = {}
                
                if name_response:
                    card_data["name"] = name_response
                if type_response:
                    card_data["type"] = type_response
                if mana_response:
                    card_data["manaCost"] = mana_response
                if set_response:
                    card_data["set"] = set_response
                if rarity_response:
                    card_data["rarity"] = rarity_response
                
                # Parse power/toughness if present
                if power_toughness_response:
                    match = re.search(r'(\d+)/(\d+)', power_toughness_response)
                    if match:
                        card_data["power"] = match.group(1)
                        card_data["toughness"] = match.group(2)
                
                return card_data
                
        except Exception as e:
            print(f"Error parsing card with Moondream query: {e}")
            # Fallback to OCR + text parsing
            extracted_text = await self.extract_text_from_image(image_base64)
            return self.parse_card_text(extracted_text)
    
    async def _query_image(self, image_base64: str, question: str) -> str:
        """Helper method to query an image with a specific question."""
        try:
            async with httpx.AsyncClient() as client:
                response = await client.post(
                    f"{self.base_url}/query",
                    headers={
                        "Content-Type": "application/json",
                        "Authorization": f"Bearer {self.api_key}"
                    },
                    json={
                        "image": image_base64,
                        "question": question
                    },
                    timeout=30.0
                )
                
                if response.status_code == 200:
                    data = response.json()
                    return data.get("answer", "")
                else:
                    print(f"Moondream query error: {response.status_code} - {response.text}")
                    return ""
                    
        except Exception as e:
            print(f"Error querying image: {e}")
            return ""
    
    def parse_card_text(self, extracted_text: str) -> Dict[str, Any]:
        """Parse card information from extracted text."""
        card_data = {}
        
        if not extracted_text:
            return card_data
        
        lines = [line.strip() for line in extracted_text.split('\n') if line.strip()]
        
        if not lines:
            return card_data
        
        # Try to identify card name (usually the first or second line)
        for i in range(min(3, len(lines))):
            line = lines[i]
            if len(line) > 2 and len(line) < 50 and not self._is_numeric(line):
                card_data["name"] = line
                break
        
        # Look for mana cost
        for line in lines:
            if re.search(r'[0-9]+', line) and ('{' in line or '}' in line or len(line) < 20):
                card_data["manaCost"] = line
                break
        
        # Look for type line
        for line in lines:
            lower_line = line.lower()
            if any(keyword in lower_line for keyword in ['creature', 'instant', 'sorcery', 'artifact', 'enchantment', 'planeswalker', 'land']):
                card_data["type"] = line
                break
        
        # Look for power/toughness
        for line in lines:
            if re.match(r'^\d+/\d+$', line):
                parts = line.split('/')
                if len(parts) == 2:
                    card_data["power"] = parts[0]
                    card_data["toughness"] = parts[1]
                break
        
        # Look for set information
        for line in lines:
            if 'set' in line.lower() or re.match(r'^[A-Z]{2,4}$', line):
                card_data["set"] = line
                break
        
        # Look for rarity
        for line in lines:
            lower_line = line.lower()
            if any(rarity in lower_line for rarity in ['common', 'uncommon', 'rare', 'mythic']):
                card_data["rarity"] = line
                break
        
        # Try to find description text
        description_lines = []
        for line in lines:
            if (len(line) > 20 and 
                not self._is_numeric(line) and 
                'set' not in line.lower() and
                'rarity' not in line.lower() and
                line != card_data.get("name")):
                description_lines.append(line)
        
        if description_lines:
            card_data["description"] = " ".join(description_lines)
        
        return card_data
    
    def _is_numeric(self, text: str) -> bool:
        """Check if text is numeric."""
        return bool(re.match(r'^[0-9\s/\-]+$', text))
