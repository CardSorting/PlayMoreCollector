import React from 'react';
import { Grid, Box, Typography } from '@mui/material';
import { Collection } from '../../types';
import CollectionCard from './CollectionCard';

interface CollectionsGridProps {
  collections: Collection[];
  onCollectionClick: (collection: Collection) => void;
  onAddCard: (collection: Collection) => void;
  onDeleteCollection: (collectionId: string) => void;
}

const CollectionsGrid: React.FC<CollectionsGridProps> = ({
  collections,
  onCollectionClick,
  onAddCard,
  onDeleteCollection
}) => {
  if (collections.length === 0) {
    return (
      <Box
        sx={{
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          minHeight: '50vh',
          textAlign: 'center',
          p: 4
        }}
      >
        <Typography variant="h5" gutterBottom>
          No Collections Yet
        </Typography>
        <Typography variant="body1" color="text.secondary" sx={{ maxWidth: 400 }}>
          Create your first collection to start organizing your trading cards
        </Typography>
      </Box>
    );
  }

  return (
    <Grid container spacing={3} sx={{ p: 3 }}>
      {collections.map((collection) => (
        <Grid item xs={12} sm={6} md={4} lg={3} key={collection.id}>
          <CollectionCard
            collection={collection}
            onCardClick={onCollectionClick}
            onAddCard={onAddCard}
            onDelete={onDeleteCollection}
          />
        </Grid>
      ))}
    </Grid>
  );
};

export default CollectionsGrid;
