export enum CardGameType {
  MAGIC_THE_GATHERING = "mtg",
  POKEMON = "pokemon",
  YUGIOH = "yugioh",
  OTHER = "other"
}

export interface Collection {
  id: string;
  name: string;
  slug: string;
  description?: string;
  cover_image_path?: string;
  date_created: string;
  card_count: number;
  preferred_game_type?: CardGameType;
}

export interface CollectionCreate {
  name: string;
  slug: string;
  description?: string;
  cover_image_path?: string;
  preferred_game_type?: CardGameType;
}

export interface TradingCard {
  id: string;
  name: string;
  set_name?: string;
  rarity?: string;
  card_type?: string;
  description?: string;
  image_path: string;
  extracted_text?: string;
  date_added: string;
  collection_id: string;
  game_type: CardGameType;
  game_specific_data?: string;
}

export interface TradingCardCreate {
  name: string;
  set_name?: string;
  rarity?: string;
  card_type?: string;
  description?: string;
  image_path: string;
  extracted_text?: string;
  game_type: CardGameType;
  game_specific_data?: string;
  collection_id: string;
}

export interface CollectionWithCards extends Collection {
  cards: TradingCard[];
}

export interface CardGameTypeInfo {
  id: string;
  display_name: string;
  card_fields: string[];
  rarity_levels: string[];
  card_types: string[];
}

export interface CardParseRequest {
  image_base64: string;
  preferred_game_type?: CardGameType;
}

export interface CardParseResponse {
  card_data: Record<string, any>;
  detected_game_type: CardGameType;
  confidence: number;
}

export interface ApiResponse<T> {
  data?: T;
  error?: string;
  message?: string;
}
