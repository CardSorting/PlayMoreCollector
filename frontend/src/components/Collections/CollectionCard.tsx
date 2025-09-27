import React from 'react';
import {
  Card,
  CardContent,
  CardMedia,
  Typography,
  IconButton,
  Box,
  Chip
} from '@mui/material';
import {
  CameraAlt,
  Delete,
  CollectionsBookmarkOutlined
} from '@mui/icons-material';
import { Collection } from '../../types';

interface CollectionCardProps {
  collection: Collection;
  onCardClick: (collection: Collection) => void;
  onAddCard: (collection: Collection) => void;
  onDelete: (collectionId: string) => void;
}

const CollectionCard: React.FC<CollectionCardProps> = ({
  collection,
  onCardClick,
  onAddCard,
  onDelete
}) => {
  return (
    <Card
      sx={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        cursor: 'pointer',
        '&:hover': {
          transform: 'translateY(-4px)',
          transition: 'transform 0.2s ease-in-out',
          boxShadow: 4
        }
      }}
      onClick={() => onCardClick(collection)}
    >
      <CardMedia
        sx={{
          height: 200,
          backgroundColor: 'grey.100',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center'
        }}
        image={collection.cover_image_path}
        title={collection.name}
      >
        {!collection.cover_image_path && (
          <CollectionsBookmarkOutlined sx={{ fontSize: 64, color: 'grey.400' }} />
        )}
      </CardMedia>
      
      <CardContent sx={{ flexGrow: 1, display: 'flex', flexDirection: 'column' }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', mb: 1 }}>
          <Typography variant="h6" component="h2" noWrap sx={{ flexGrow: 1 }}>
            {collection.name}
          </Typography>
          <Box>
            <IconButton
              size="small"
              onClick={(e) => {
                e.stopPropagation();
                onAddCard(collection);
              }}
              aria-label="add card"
            >
              <CameraAlt fontSize="small" />
            </IconButton>
            <IconButton
              size="small"
              onClick={(e) => {
                e.stopPropagation();
                onDelete(collection.id);
              }}
              aria-label="delete collection"
            >
              <Delete fontSize="small" />
            </IconButton>
          </Box>
        </Box>
        
        <Box sx={{ display: 'flex', gap: 1, mb: 1 }}>
          <Chip
            label={`${collection.card_count} cards`}
            size="small"
            variant="outlined"
          />
          {collection.preferred_game_type && (
            <Chip
              label={collection.preferred_game_type}
              size="small"
              color="primary"
              variant="outlined"
            />
          )}
        </Box>
        
        {collection.description && (
          <Typography
            variant="body2"
            color="text.secondary"
            sx={{
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              display: '-webkit-box',
              WebkitLineClamp: 2,
              WebkitBoxOrient: 'vertical',
            }}
          >
            {collection.description}
          </Typography>
        )}
      </CardContent>
    </Card>
  );
};

export default CollectionCard;
