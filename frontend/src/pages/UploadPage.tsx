import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Alert,
  CircularProgress,
  Breadcrumbs,
  Link,
  Paper,
  Container
} from '@mui/material';
import { ArrowBack } from '@mui/icons-material';
import { useParams, useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { collectionsApi, cardsApi } from '../services/api';
import { Collection } from '../types';
import Header from '../components/Layout/Header';
import CardUpload from '../components/Cards/CardUpload';

const UploadPage: React.FC = () => {
  const { collectionId } = useParams<{ collectionId: string }>();
  const navigate = useNavigate();
  const { state, dispatch } = useApp();
  const [collection, setCollection] = useState<Collection | null>(null);
  const [uploadError, setUploadError] = useState<string | null>(null);

  useEffect(() => {
    if (collectionId) {
      loadCollection(collectionId);
    } else {
      // If no collection ID, redirect to home
      navigate('/');
    }
  }, [collectionId, navigate]);

  const loadCollection = async (id: string) => {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const collectionData = await collectionsApi.getById(id);
      setCollection(collectionData);
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load collection' });
      navigate('/');
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleCardUpload = async (file: File) => {
    if (!collection) return;

    try {
      setUploadError(null);
      dispatch({ type: 'SET_LOADING', payload: true });
      
      const parseResponse = await cardsApi.uploadAndParse(file, collection.id);
      
      // Create card with parsed data
      const cardData = {
        name: parseResponse.card_data.name || 'Unknown Card',
        set_name: parseResponse.card_data.set,
        rarity: parseResponse.card_data.rarity,
        card_type: parseResponse.card_data.type,
        description: parseResponse.card_data.description,
        image_path: '', // This would be set by the backend
        game_type: parseResponse.detected_game_type,
        collection_id: collection.id
      };

      const newCard = await cardsApi.create(cardData);
      dispatch({ type: 'ADD_CARD', payload: newCard });
      
      // Navigate back to the collection page
      navigate(`/collections/${collection.id}`);
    } catch (error) {
      setUploadError('Failed to upload and parse card');
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleBackClick = () => {
    if (collection) {
      navigate(`/collections/${collection.id}`);
    } else {
      navigate('/');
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
      <Box sx={{ flexGrow: 1 }}>
        <Header />
        <Container maxWidth="md" sx={{ mt: 4, mb: 4 }}>
          <Alert severity="error">
            Collection not found
          </Alert>
        </Container>
      </Box>
    );
  }

  return (
    <Box sx={{ flexGrow: 1 }}>
      <Header />
      <Container maxWidth="md" sx={{ mt: 4, mb: 4 }}>
        {/* Breadcrumbs */}
        <Breadcrumbs sx={{ mb: 3 }}>
          <Link
            color="inherit"
            href="/"
            onClick={(e) => {
              e.preventDefault();
              navigate('/');
            }}
            sx={{ cursor: 'pointer' }}
          >
            Collections
          </Link>
          <Link
            color="inherit"
            href={`/collections/${collection.id}`}
            onClick={(e) => {
              e.preventDefault();
              navigate(`/collections/${collection.id}`);
            }}
            sx={{ cursor: 'pointer' }}
          >
            {collection.name}
          </Link>
          <Typography color="text.primary">Upload Card</Typography>
        </Breadcrumbs>

        {/* Page Header */}
        <Paper sx={{ p: 3, mb: 3 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, mb: 2 }}>
            <ArrowBack 
              sx={{ cursor: 'pointer' }} 
              onClick={handleBackClick}
            />
            <Typography variant="h4" component="h1">
              Add Card to {collection.name}
            </Typography>
          </Box>
          <Typography variant="body1" color="text.secondary">
            Upload an image of your trading card to automatically detect its information and add it to your collection.
          </Typography>
        </Paper>

        {/* Upload Component */}
        <Paper sx={{ p: 3 }}>
          <CardUpload
            onUpload={handleCardUpload}
            isLoading={state.isLoading}
            error={uploadError}
          />
        </Paper>

        {/* Error Display */}
        {uploadError && (
          <Alert severity="error" sx={{ mt: 2 }}>
            {uploadError}
          </Alert>
        )}
      </Container>
    </Box>
  );
};

export default UploadPage;
