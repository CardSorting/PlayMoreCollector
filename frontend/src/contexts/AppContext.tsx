import React, { createContext, useContext, useReducer, ReactNode } from 'react';
import { Collection, TradingCard, CardGameTypeInfo } from '../types';

interface AppState {
  collections: Collection[];
  currentCards: TradingCard[];
  gameTypes: CardGameTypeInfo[];
  isLoading: boolean;
  error: string | null;
}

type AppAction =
  | { type: 'SET_LOADING'; payload: boolean }
  | { type: 'SET_ERROR'; payload: string | null }
  | { type: 'SET_COLLECTIONS'; payload: Collection[] }
  | { type: 'ADD_COLLECTION'; payload: Collection }
  | { type: 'UPDATE_COLLECTION'; payload: Collection }
  | { type: 'DELETE_COLLECTION'; payload: string }
  | { type: 'REFRESH_COLLECTIONS' }
  | { type: 'SET_CARDS'; payload: TradingCard[] }
  | { type: 'ADD_CARD'; payload: TradingCard }
  | { type: 'UPDATE_CARD'; payload: TradingCard }
  | { type: 'DELETE_CARD'; payload: string }
  | { type: 'SET_GAME_TYPES'; payload: CardGameTypeInfo[] };

const initialState: AppState = {
  collections: [],
  currentCards: [],
  gameTypes: [],
  isLoading: false,
  error: null,
};

const appReducer = (state: AppState, action: AppAction): AppState => {
  switch (action.type) {
    case 'SET_LOADING':
      return { ...state, isLoading: action.payload };
    case 'SET_ERROR':
      return { ...state, error: action.payload };
    case 'SET_COLLECTIONS':
      return { ...state, collections: action.payload };
    case 'ADD_COLLECTION':
      return { ...state, collections: [...state.collections, action.payload] };
    case 'UPDATE_COLLECTION':
      return {
        ...state,
        collections: state.collections.map(c =>
          c.id === action.payload.id ? action.payload : c
        ),
      };
    case 'DELETE_COLLECTION':
      return {
        ...state,
        collections: state.collections.filter(c => c.id !== action.payload),
      };
    case 'REFRESH_COLLECTIONS':
      // This action will trigger a reload in components that use it
      return state;
    case 'SET_CARDS':
      return { ...state, currentCards: action.payload };
    case 'ADD_CARD':
      return { ...state, currentCards: [...state.currentCards, action.payload] };
    case 'UPDATE_CARD':
      return {
        ...state,
        currentCards: state.currentCards.map(c =>
          c.id === action.payload.id ? action.payload : c
        ),
      };
    case 'DELETE_CARD':
      return {
        ...state,
        currentCards: state.currentCards.filter(c => c.id !== action.payload),
      };
    case 'SET_GAME_TYPES':
      return { ...state, gameTypes: action.payload };
    default:
      return state;
  }
};

interface AppContextType {
  state: AppState;
  dispatch: React.Dispatch<AppAction>;
}

const AppContext = createContext<AppContextType | undefined>(undefined);

export const AppProvider: React.FC<{ children: ReactNode }> = ({ children }) => {
  const [state, dispatch] = useReducer(appReducer, initialState);

  return (
    <AppContext.Provider value={{ state, dispatch }}>
      {children}
    </AppContext.Provider>
  );
};

export const useApp = () => {
  const context = useContext(AppContext);
  if (context === undefined) {
    throw new Error('useApp must be used within an AppProvider');
  }
  return context;
};
