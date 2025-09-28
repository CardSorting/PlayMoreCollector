import React, { useState, useEffect } from 'react';
import {
  Box,
  Fab,
  Alert,
  CircularProgress
} from '@mui/material';
import { CameraAlt } from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';
import { useApp } from '../contexts/AppContext';
import { collectionsApi } from '../services/api';
import { Collection } from '../types';
import Header from '../components/Layout/Header';
import CollectionsGrid from '../components/Collections/CollectionsGrid';

const HomePage: React.FC = () => {
  const navigate = useNavigate();
  const { state, dispatch } = useApp();

  useEffect(() => {
    loadCollections();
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
    navigate(`/collections/${collection.slug}`);
  };

  const handleCameraClick = () => {
    navigate('/upload');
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
        onDeleteCollection={handleDeleteCollection}
      />
      
      <Fab
        color="primary"
        aria-label="add card"
        sx={{ position: 'fixed', bottom: 16, right: 16 }}
        onClick={handleCameraClick}
      >
        <CameraAlt />
      </Fab>

    </Box>
  );
};

export default HomePage;
