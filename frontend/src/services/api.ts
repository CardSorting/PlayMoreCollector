import axios from 'axios';
import {
  Collection,
  CollectionCreate,
  TradingCard,
  TradingCardCreate,
  CollectionWithCards,
  CardGameTypeInfo,
  CardParseResponse
} from '../types';

const API_BASE_URL = import.meta.env.VITE_API_URL || '/api';

const api = axios.create({
  baseURL: API_BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Collections API
export const collectionsApi = {
  getAll: async (): Promise<Collection[]> => {
    const response = await api.get('/collections/');
    return response.data;
  },

  getById: async (id: string): Promise<CollectionWithCards> => {
    const response = await api.get(`/collections/${id}`);
    return response.data;
  },

  create: async (collection: CollectionCreate): Promise<Collection> => {
    const response = await api.post('/collections/', collection);
    return response.data;
  },

  update: async (id: string, collection: Partial<CollectionCreate>): Promise<Collection> => {
    const response = await api.put(`/collections/${id}`, collection);
    return response.data;
  },

  delete: async (id: string): Promise<void> => {
    await api.delete(`/collections/${id}`);
  },

  getCards: async (id: string): Promise<TradingCard[]> => {
    const response = await api.get(`/collections/${id}/cards`);
    return response.data;
  },

  getBySlug: async (slug: string): Promise<CollectionWithCards> => {
    const response = await api.get(`/collections/slug/${slug}`);
    return response.data;
  },

  getCardsBySlug: async (slug: string): Promise<TradingCard[]> => {
    const response = await api.get(`/collections/slug/${slug}/cards`);
    return response.data;
  }
};

// Cards API
export const cardsApi = {
  getAll: async (): Promise<TradingCard[]> => {
    const response = await api.get('/cards/');
    return response.data;
  },

  getById: async (id: string): Promise<TradingCard> => {
    const response = await api.get(`/cards/${id}`);
    return response.data;
  },

  create: async (card: TradingCardCreate): Promise<TradingCard> => {
    const response = await api.post('/cards/', card);
    return response.data;
  },

  update: async (id: string, card: Partial<TradingCardCreate>): Promise<TradingCard> => {
    const response = await api.put(`/cards/${id}`, card);
    return response.data;
  },

  delete: async (id: string): Promise<void> => {
    await api.delete(`/cards/${id}`);
  },

  uploadImage: async (file: File): Promise<{ file_path: string; filename: string }> => {
    const formData = new FormData();
    formData.append('file', file);
    const response = await api.post('/cards/upload', formData, {
      headers: {
        'Content-Type': 'multipart/form-data',
      },
    });
    return response.data;
  },

  parseFromImage: async (imageBase64: string, preferredGameType?: string): Promise<CardParseResponse> => {
    const response = await api.post('/cards/parse', {
      image_base64: imageBase64,
      preferred_game_type: preferredGameType
    });
    return response.data;
  },

  uploadAndParse: async (file: File): Promise<CardParseResponse> => {
    const formData = new FormData();
    formData.append('file', file);
    const response = await api.post('/cards/upload-and-parse', formData, {
      headers: {
        'Content-Type': 'multipart/form-data',
      },
    });
    return response.data;
  },

  createWithAutoCollection: async (cardData: any): Promise<TradingCard> => {
    const response = await api.post('/cards/create-with-auto-collection', cardData);
    return response.data;
  }
};

// Game Types API
export const gameTypesApi = {
  getAll: async (): Promise<CardGameTypeInfo[]> => {
    const response = await api.get('/game-types/');
    return response.data;
  },

  getById: async (id: string): Promise<CardGameTypeInfo> => {
    const response = await api.get(`/game-types/${id}`);
    return response.data;
  }
};

export default api;
