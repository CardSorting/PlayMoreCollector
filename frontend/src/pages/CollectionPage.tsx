import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Fab,
  Alert,
  CircularProgress,
  Breadcrumbs,
  Link
} from '@mui/material';
import { Add } from '@mui/icons-material';
import { useParams, useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { collectionsApi, cardsApi } from '../services/api';
import { Collection, TradingCard } from '../types';
import Header from '../components/Layout/Header';
import CardsGrid from '../components/Cards/CardsGrid';

const CollectionPage: React.FC = () => {
  const { slug } = useParams<{ slug: string }>();
  const navigate = useNavigate();
  const { state, dispatch } = useApp();
  const [collection, setCollection] = useState<Collection | null>(null);

  useEffect(() => {
    if (slug) {
      loadCollection(slug);
      loadCards(slug);
    }
  }, [slug]);

  const loadCollection = async (collectionSlug: string) => {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const collectionData = await collectionsApi.getBySlug(collectionSlug);
      setCollection(collectionData);
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load collection' });
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const loadCards = async (collectionSlug: string) => {
    try {
      const cards = await collectionsApi.getCardsBySlug(collectionSlug);
      dispatch({ type: 'SET_CARDS', payload: cards });
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load cards' });
    }
  };

  const handleCardClick = (card: TradingCard) => {
    navigate(`/cards/${card.id}`);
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
        onClick={() => navigate(`/collections/${slug}/upload`)}
      >
        <Add />
      </Fab>

    </Box>
  );
};

export default CollectionPage;
