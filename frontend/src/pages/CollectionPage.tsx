import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Fab,
  Alert,
  CircularProgress,
  Breadcrumbs,
  Link,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button
} from '@mui/material';
import { Add, ArrowBack } from '@mui/icons-material';
import { useParams, useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { collectionsApi, cardsApi } from '../services/api';
import { Collection, TradingCard } from '../types';
import Header from '../components/Layout/Header';
import CardsGrid from '../components/Cards/CardsGrid';
import CardDetail from '../components/Cards/CardDetail';
import CardUpload from '../components/Cards/CardUpload';

const CollectionPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { state, dispatch } = useApp();
  const [collection, setCollection] = useState<Collection | null>(null);
  const [selectedCard, setSelectedCard] = useState<TradingCard | null>(null);
  const [showCardUpload, setShowCardUpload] = useState(false);
  const [showCardDetail, setShowCardDetail] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  useEffect(() => {
    if (id) {
      loadCollection(id);
      loadCards(id);
    }
  }, [id]);

  const loadCollection = async (collectionId: string) => {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const collectionData = await collectionsApi.getById(collectionId);
      setCollection(collectionData);
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load collection' });
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const loadCards = async (collectionId: string) => {
    try {
      const cards = await collectionsApi.getCards(collectionId);
      dispatch({ type: 'SET_CARDS', payload: cards });
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load cards' });
    }
  };

  const handleCardClick = (card: TradingCard) => {
    setSelectedCard(card);
    setShowCardDetail(true);
  };

  const handleCardUpload = async (file: File) => {
    if (!id) return;

    try {
      setUploadError(null);
      dispatch({ type: 'SET_LOADING', payload: true });
      
      const parseResponse = await cardsApi.uploadAndParse(file, id);
      
      // Create card with parsed data
      const cardData = {
        name: parseResponse.card_data.name || 'Unknown Card',
        set_name: parseResponse.card_data.set,
        rarity: parseResponse.card_data.rarity,
        card_type: parseResponse.card_data.type,
        description: parseResponse.card_data.description,
        image_path: '', // This would be set by the backend
        game_type: parseResponse.detected_game_type,
        collection_id: id
      };

      const newCard = await cardsApi.create(cardData);
      dispatch({ type: 'ADD_CARD', payload: newCard });
      
      // Refresh collection data
      await loadCollection(id);
      setShowCardUpload(false);
    } catch (error) {
      setUploadError('Failed to upload and parse card');
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleDeleteCard = async (cardId: string) => {
    if (window.confirm('Are you sure you want to delete this card?')) {
      try {
        dispatch({ type: 'SET_LOADING', payload: true });
        await cardsApi.delete(cardId);
        dispatch({ type: 'DELETE_CARD', payload: cardId });
        
        // Refresh collection data
        if (id) {
          await loadCollection(id);
        }
      } catch (error) {
        dispatch({ type: 'SET_ERROR', payload: 'Failed to delete card' });
      } finally {
        dispatch({ type: 'SET_LOADING', payload: false });
      }
    }
  };

  if (state.isLoading && !collection) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
        <CircularProgress />
      </Box>
    );
  }

  if (!collection) {
    return (
      <Box sx={{ p: 3 }}>
        <Alert severity="error">Collection not found</Alert>
      </Box>
    );
  }

  return (
    <Box sx={{ flexGrow: 1 }}>
      <Header />
      
      <Box sx={{ p: 3 }}>
        <Breadcrumbs sx={{ mb: 3 }}>
          <Link
            component="button"
            variant="body1"
            onClick={() => navigate('/')}
            sx={{ textDecoration: 'none' }}
          >
            Collections
          </Link>
          <Typography color="text.primary">{collection.name}</Typography>
        </Breadcrumbs>

        <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, mb: 3 }}>
          <Typography variant="h4" component="h1">
            {collection.name}
          </Typography>
          {collection.preferred_game_type && (
            <Typography variant="subtitle1" color="text.secondary">
              ({collection.preferred_game_type})
            </Typography>
          )}
        </Box>

        {collection.description && (
          <Typography variant="body1" color="text.secondary" sx={{ mb: 3 }}>
            {collection.description}
          </Typography>
        )}

        {state.error && (
          <Alert severity="error" sx={{ mb: 3 }} onClose={() => dispatch({ type: 'SET_ERROR', payload: null })}>
            {state.error}
          </Alert>
        )}
      </Box>
      
      <CardsGrid
        cards={state.currentCards}
        onCardClick={handleCardClick}
        onDeleteCard={handleDeleteCard}
      />
      
      <Fab
        color="primary"
        aria-label="add card"
        sx={{ position: 'fixed', bottom: 16, right: 16 }}
        onClick={() => setShowCardUpload(true)}
      >
        <Add />
      </Fab>

      {/* Card Upload Dialog */}
      <Dialog 
        open={showCardUpload} 
        onClose={() => {
          setShowCardUpload(false);
          setUploadError(null);
        }}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle>
          Add Card to {collection.name}
        </DialogTitle>
        <DialogContent>
          <CardUpload
            onUpload={handleCardUpload}
            isLoading={state.isLoading}
            error={uploadError}
          />
        </DialogContent>
      </Dialog>

      {/* Card Detail Dialog */}
      <Dialog 
        open={showCardDetail} 
        onClose={() => {
          setShowCardDetail(false);
          setSelectedCard(null);
        }}
        maxWidth="md"
        fullWidth
      >
        <DialogContent>
          {selectedCard && <CardDetail card={selectedCard} />}
        </DialogContent>
      </Dialog>
    </Box>
  );
};

export default CollectionPage;
