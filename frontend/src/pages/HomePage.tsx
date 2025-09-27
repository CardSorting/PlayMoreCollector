import React, { useState, useEffect } from 'react';
import {
  Box,
  Fab,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button,
  Typography,
  Alert,
  CircularProgress
} from '@mui/material';
import { Add, CameraAlt } from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { collectionsApi, cardsApi } from '../services/api';
import { Collection, CardGameTypeInfo } from '../types';
import Header from '../components/Layout/Header';
import CollectionsGrid from '../components/Collections/CollectionsGrid';
import AddCollectionDialog from '../components/Collections/AddCollectionDialog';
import CardUpload from '../components/Cards/CardUpload';

const HomePage: React.FC = () => {
  const navigate = useNavigate();
  const { state, dispatch } = useApp();
  const [showAddCollection, setShowAddCollection] = useState(false);
  const [showCameraOptions, setShowCameraOptions] = useState(false);
  const [selectedCollection, setSelectedCollection] = useState<Collection | null>(null);
  const [showCardUpload, setShowCardUpload] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  useEffect(() => {
    loadCollections();
    loadGameTypes();
  }, []);

  const loadCollections = async () => {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const collections = await collectionsApi.getAll();
      dispatch({ type: 'SET_COLLECTIONS', payload: collections });
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to load collections' });
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const loadGameTypes = async () => {
    try {
      // This would load game types from API
      const gameTypes: CardGameTypeInfo[] = [
        { id: 'mtg', display_name: 'Magic: The Gathering', card_fields: [], rarity_levels: [], card_types: [] },
        { id: 'pokemon', display_name: 'Pokémon TCG', card_fields: [], rarity_levels: [], card_types: [] },
        { id: 'yugioh', display_name: 'Yu-Gi-Oh!', card_fields: [], rarity_levels: [], card_types: [] },
        { id: 'other', display_name: 'Other', card_fields: [], rarity_levels: [], card_types: [] }
      ];
      dispatch({ type: 'SET_GAME_TYPES', payload: gameTypes });
    } catch (error) {
      console.error('Failed to load game types:', error);
    }
  };

  const handleCreateCollection = async (collectionData: any) => {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const newCollection = await collectionsApi.create(collectionData);
      dispatch({ type: 'ADD_COLLECTION', payload: newCollection });
    } catch (error) {
      dispatch({ type: 'SET_ERROR', payload: 'Failed to create collection' });
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleDeleteCollection = async (collectionId: string) => {
    if (window.confirm('Are you sure you want to delete this collection? This will also delete all cards in this collection.')) {
      try {
        dispatch({ type: 'SET_LOADING', payload: true });
        await collectionsApi.delete(collectionId);
        dispatch({ type: 'DELETE_COLLECTION', payload: collectionId });
      } catch (error) {
        dispatch({ type: 'SET_ERROR', payload: 'Failed to delete collection' });
      } finally {
        dispatch({ type: 'SET_LOADING', payload: false });
      }
    }
  };

  const handleCollectionClick = (collection: Collection) => {
    navigate(`/collections/${collection.id}`);
  };

  const handleAddCard = (collection: Collection) => {
    setSelectedCollection(collection);
    setShowCardUpload(true);
  };

  const handleCardUpload = async (file: File) => {
    if (!selectedCollection) return;

    try {
      setUploadError(null);
      dispatch({ type: 'SET_LOADING', payload: true });
      
      const parseResponse = await cardsApi.uploadAndParse(file, selectedCollection.id);
      
      // Create card with parsed data
      const cardData = {
        name: parseResponse.card_data.name || 'Unknown Card',
        set_name: parseResponse.card_data.set,
        rarity: parseResponse.card_data.rarity,
        card_type: parseResponse.card_data.type,
        description: parseResponse.card_data.description,
        image_path: '', // This would be set by the backend
        game_type: parseResponse.detected_game_type,
        collection_id: selectedCollection.id
      };

      const newCard = await cardsApi.create(cardData);
      dispatch({ type: 'ADD_CARD', payload: newCard });
      
      // Refresh collections to update card count
      await loadCollections();
      setShowCardUpload(false);
      setSelectedCollection(null);
    } catch (error) {
      setUploadError('Failed to upload and parse card');
    } finally {
      dispatch({ type: 'SET_LOADING', payload: false });
    }
  };

  const handleCameraClick = () => {
    if (state.collections.length === 0) {
      alert('Please create a collection first');
      return;
    }
    setShowCameraOptions(true);
  };

  if (state.isLoading && state.collections.length === 0) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box sx={{ flexGrow: 1 }}>
      <Header onCameraClick={handleCameraClick} />
      
      {state.error && (
        <Alert severity="error" sx={{ m: 2 }} onClose={() => dispatch({ type: 'SET_ERROR', payload: null })}>
          {state.error}
        </Alert>
      )}
      
      <CollectionsGrid
        collections={state.collections}
        onCollectionClick={handleCollectionClick}
        onAddCard={handleAddCard}
        onDeleteCollection={handleDeleteCollection}
      />
      
      <Fab
        color="primary"
        aria-label="add collection"
        sx={{ position: 'fixed', bottom: 16, right: 16 }}
        onClick={() => setShowAddCollection(true)}
      >
        <Add />
      </Fab>

      {/* Add Collection Dialog */}
      <AddCollectionDialog
        open={showAddCollection}
        onClose={() => setShowAddCollection(false)}
        onSubmit={handleCreateCollection}
        gameTypes={state.gameTypes}
      />

      {/* Camera Options Dialog */}
      <Dialog open={showCameraOptions} onClose={() => setShowCameraOptions(false)}>
        <DialogTitle>Add Card to Collection</DialogTitle>
        <DialogContent>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            Select a collection to add a card to:
          </Typography>
          {state.collections.map((collection) => (
            <Button
              key={collection.id}
              fullWidth
              variant="outlined"
              startIcon={<CameraAlt />}
              onClick={() => {
                setShowCameraOptions(false);
                handleAddCard(collection);
              }}
              sx={{ mb: 1, justifyContent: 'flex-start' }}
            >
              {collection.name} ({collection.card_count} cards)
            </Button>
          ))}
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setShowCameraOptions(false)}>Cancel</Button>
        </DialogActions>
      </Dialog>

      {/* Card Upload Dialog */}
      <Dialog 
        open={showCardUpload} 
        onClose={() => {
          setShowCardUpload(false);
          setSelectedCollection(null);
          setUploadError(null);
        }}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle>
          Add Card to {selectedCollection?.name}
        </DialogTitle>
        <DialogContent>
          <CardUpload
            onUpload={handleCardUpload}
            isLoading={state.isLoading}
            error={uploadError}
          />
        </DialogContent>
        <DialogActions>
          <Button onClick={() => {
            setShowCardUpload(false);
            setSelectedCollection(null);
            setUploadError(null);
          }}>
            Cancel
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
};

export default HomePage;
