import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Alert,
  CircularProgress,
  Breadcrumbs,
  Link,
  IconButton
} from '@mui/material';
import { ArrowBack } from '@mui/icons-material';
import { useParams, useNavigate } from 'react-router-dom';
import { cardsApi, collectionsApi } from '../services/api';
import { TradingCard, Collection } from '../types';
import Header from '../components/Layout/Header';
import CardDetail from '../components/Cards/CardDetail';

const CardDetailPage: React.FC = () => {
  const { cardId } = useParams<{ cardId: string }>();
  const navigate = useNavigate();
  const [card, setCard] = useState<TradingCard | null>(null);
  const [collection, setCollection] = useState<Collection | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (cardId) {
      loadCard(cardId);
    }
  }, [cardId]);

  const loadCard = async (cardId: string) => {
    try {
      setIsLoading(true);
      setError(null);
      
      const cardData = await cardsApi.getById(cardId);
      setCard(cardData);
      
      // Load collection data if available
      if (cardData.collection_id) {
        try {
          const collectionData = await collectionsApi.getById(cardData.collection_id);
          setCollection(collectionData);
        } catch (collectionError) {
          // Collection might not exist, but we can still show the card
          console.warn('Failed to load collection:', collectionError);
        }
      }
    } catch (error) {
      console.error('Failed to load card:', error);
      setError('Failed to load card details');
    } finally {
      setIsLoading(false);
    }
  };

  const handleBack = () => {
    if (collection) {
      navigate(`/collections/${collection.slug}`);
    } else {
      navigate('/');
    }
  };

  if (isLoading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
        <CircularProgress />
      </Box>
    );
  }

  if (error || !card) {
    return (
      <Box sx={{ flexGrow: 1 }}>
        <Header />
        <Box sx={{ p: 3 }}>
          <Alert severity="error" sx={{ mb: 2 }}>
            {error || 'Card not found'}
          </Alert>
          <IconButton onClick={handleBack} sx={{ mb: 2 }}>
            <ArrowBack />
            <Typography variant="body2" sx={{ ml: 1 }}>
              Go Back
            </Typography>
          </IconButton>
        </Box>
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
          {collection && (
            <Link
              component="button"
              variant="body1"
              onClick={() => navigate(`/collections/${collection.id}`)}
              sx={{ textDecoration: 'none' }}
            >
              {collection.name}
            </Link>
          )}
          <Typography color="text.primary">{card.name}</Typography>
        </Breadcrumbs>

        <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, mb: 3 }}>
          <IconButton onClick={handleBack}>
            <ArrowBack />
          </IconButton>
          <Typography variant="h4" component="h1">
            {card.name}
          </Typography>
        </Box>

        <CardDetail card={card} />
      </Box>
    </Box>
  );
};

export default CardDetailPage;
