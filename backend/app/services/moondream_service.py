import moondream as md
import base64
import re
from typing import Dict, Any, Optional
from PIL import Image
import io
from ..config import settings


class MoondreamService:
    def __init__(self):
        self.api_key = settings.moondream_api_key
        self.base_url = settings.moondream_base_url
        
        # Initialize the Moondream model
        # Hardcoded API key for testing
        hardcoded_api_key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJrZXlfaWQiOiJiMmZkMDE3OS0yOTBiLTRkNjUtYWMyMy1jYTJmNzA0NGEzNzEiLCJvcmdfaWQiOiJqR0EyY2RNMlBZcThvRW52elVKSDdTR0ZoUkdiYVU3bSIsImlhdCI6MTc1OTAxMjk3NSwidmVyIjoxfQ.Cy4yiXwDprhuGmiOX5ni0rZL1D1VxiEA3qtkrUYNsRI"
        
        if hardcoded_api_key:
            # Use Moondream Cloud with hardcoded API key
            self.model = md.vl(api_key=hardcoded_api_key)
            self.has_api_key = True
            print("✅ Using hardcoded Moondream API key")
        else:
            # No API key provided - service will return empty results
            self.model = None
            self.has_api_key = False
            print("⚠️  No Moondream API key provided. Please get a free API key from https://moondream.ai/")
        
    def _base64_to_image(self, image_base64: str) -> Image.Image:
        """Convert base64 string to PIL Image."""
        try:
            # Remove data URL prefix if present
            if ',' in image_base64:
                image_base64 = image_base64.split(',')[1]
            
            image_data = base64.b64decode(image_base64)
            image = Image.open(io.BytesIO(image_data))
            return image
        except Exception as e:
            print(f"Error converting base64 to image: {e}")
            raise

    async def caption_image(self, image_base64: str, length: str = "normal") -> str:
        """Generate a caption for an image using Moondream's caption capability."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return ""
        
        try:
            image = self._base64_to_image(image_base64)
            result = self.model.caption(image, length=length)
            return result["caption"]
        except Exception as e:
            print(f"Error generating caption with Moondream: {e}")
            return ""

    async def extract_text_from_image(self, image_base64: str) -> str:
        """Extract text from an image using Moondream's query capability for OCR."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return ""
        
        try:
            image = self._base64_to_image(image_base64)
            result = self.model.query(image, "Extract all text from this image. List each line of text separately.")
            return result["answer"]
        except Exception as e:
            print(f"Error extracting text with Moondream: {e}")
            return ""
    
    async def parse_card_with_query(self, image_base64: str) -> Dict[str, Any]:
        """Parse card information using Moondream's query capability."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return {}
        
        try:
            image = self._base64_to_image(image_base64)
            
            # First, get a general caption to understand the card
            caption_result = self.model.caption(image, length="normal")
            caption = caption_result["caption"]
            
            # Query for card name
            name_result = self.model.query(image, "What is the name of this trading card?")
            name_response = name_result["answer"]
            
            # Query for card type
            type_result = self.model.query(image, "What type of card is this? (Creature, Instant, Sorcery, etc.)")
            type_response = type_result["answer"]
            
            # Query for mana cost
            mana_result = self.model.query(image, "What is the mana cost of this card?")
            mana_response = mana_result["answer"]
            
            # Query for power/toughness if it's a creature
            power_toughness_result = self.model.query(image, "What is the power and toughness of this creature? (format: X/Y)")
            power_toughness_response = power_toughness_result["answer"]
            
            # Query for set information
            set_result = self.model.query(image, "What set is this card from?")
            set_response = set_result["answer"]
            
            # Query for rarity
            rarity_result = self.model.query(image, "What is the rarity of this card? (Common, Uncommon, Rare, Mythic)")
            rarity_response = rarity_result["answer"]
            
            card_data = {}
            
            # Add caption for general context
            if caption:
                card_data["caption"] = caption
            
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
    
    async def query_image(self, image_base64: str, question: str) -> str:
        """Query an image with a specific question using Moondream."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return ""
        
        try:
            image = self._base64_to_image(image_base64)
            result = self.model.query(image, question)
            return result["answer"]
        except Exception as e:
            print(f"Error querying image: {e}")
            return ""

    async def detect_objects(self, image_base64: str, object_name: str) -> list:
        """Detect specific objects in an image and return bounding boxes."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return []
        
        try:
            image = self._base64_to_image(image_base64)
            result = self.model.detect(image, object_name)
            return result["objects"]
        except Exception as e:
            print(f"Error detecting objects: {e}")
            return []

    async def point_to_object(self, image_base64: str, object_name: str) -> list:
        """Get coordinates of specific objects in an image."""
        if not self.has_api_key or not self.model:
            print("⚠️  Moondream API key not available")
            return []
        
        try:
            image = self._base64_to_image(image_base64)
            result = self.model.point(image, object_name)
            return result["points"]
        except Exception as e:
            print(f"Error pointing to object: {e}")
            return []
    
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
