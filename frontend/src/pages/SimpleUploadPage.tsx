import React, { useState } from 'react';
import {
  Box,
  Typography,
  Alert,
  Breadcrumbs,
  Link,
  Paper,
  Container,
  Button
} from '@mui/material';
import { ArrowBack, CheckCircle } from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { cardsApi, collectionsApi } from '../services/api';
import Header from '../components/Layout/Header';
import CardUpload from '../components/Cards/CardUpload';

const SimpleUploadPage: React.FC = () => {
  const navigate = useNavigate();
  const { state, dispatch } = useApp();
  const [uploadError, setUploadError] = useState<string | null>(null);
  const [uploadSuccess, setUploadSuccess] = useState<boolean>(false);
  const [createdCard, setCreatedCard] = useState<any>(null);

  const handleCardUpload = async (file: File) => {
    try {
      setUploadError(null);
      setUploadSuccess(false);
      dispatch({ type: 'SET_LOADING', payload: true });
      
      // Parse the card from image
      const parseResponse = await cardsApi.uploadAndParse(file);
      
      // Create card with auto-collection assignment
      const cardData = {
        name: parseResponse.card_data.name || 'Unknown Card',
        set_name: parseResponse.card_data.set,
        rarity: parseResponse.card_data.rarity,
        card_type: parseResponse.card_data.type,
        description: parseResponse.card_data.description,
        image_path: '', // This would be set by the backend
        game_type: parseResponse.detected_game_type,
        extracted_text: parseResponse.card_data.extracted_text
      };

      const newCard = await cardsApi.createWithAutoCollection(cardData);
      setCreatedCard(newCard);
      setUploadSuccess(true);
      
      // Refresh collections to show the new card
      dispatch({ type: 'REFRESH_COLLECTIONS' });
      
      // Reload collections from the API
      try {
        const collections = await collectionsApi.getAll();
        dispatch({ type: 'SET_COLLECTIONS', payload: collections });
      } catch (error) {
        console.error('Failed to refresh collections:', error);
      }
      
    } catch (error) {
      console.error('Upload error:', error);
      setUploadError('Failed to upload and parse card. Please try again.');
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleBackClick = () => {
    navigate('/');
  };

  const handleUploadAnother = () => {
    setUploadSuccess(false);
    setCreatedCard(null);
    setUploadError(null);
  };

  if (uploadSuccess && createdCard) {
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
            <Typography color="text.primary">Upload Card</Typography>
          </Breadcrumbs>

          {/* Success Message */}
          <Paper sx={{ p: 4, textAlign: 'center', mb: 3 }}>
            <CheckCircle sx={{ fontSize: 80, color: 'success.main', mb: 2 }} />
            <Typography variant="h4" component="h1" sx={{ mb: 2 }}>
              Card Added Successfully!
            </Typography>
            <Typography variant="h6" sx={{ mb: 1 }}>
              {createdCard.name}
            </Typography>
            <Typography variant="body1" color="text.secondary" sx={{ mb: 3 }}>
              Your card has been automatically added to the {createdCard.game_type} collection.
            </Typography>
            <Box sx={{ display: 'flex', gap: 2, justifyContent: 'center' }}>
              <Button
                variant="outlined"
                onClick={handleUploadAnother}
                sx={{ px: 3 }}
              >
                Upload Another Card
              </Button>
              <Button
                variant="contained"
                onClick={() => navigate('/')}
                sx={{ px: 3 }}
              >
                View Collections
              </Button>
            </Box>
          </Paper>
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
              Add New Card
            </Typography>
          </Box>
          <Typography variant="body1" color="text.secondary">
            Upload an image of your trading card and it will be automatically organized into the appropriate collection based on the game type detected.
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

export default SimpleUploadPage;
