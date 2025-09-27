import React from 'react';
import {
  Grid,
  Card,
  CardContent,
  CardMedia,
  Typography,
  Box,
  Chip,
  IconButton
} from '@mui/material';
import { Edit, Delete } from '@mui/icons-material';
import { TradingCard } from '../../types';

interface CardsGridProps {
  cards: TradingCard[];
  onCardClick: (card: TradingCard) => void;
  onEditCard?: (card: TradingCard) => void;
  onDeleteCard?: (cardId: string) => void;
}

const CardsGrid: React.FC<CardsGridProps> = ({
  cards,
  onCardClick,
  onEditCard,
  onDeleteCard
}) => {
  if (cards.length === 0) {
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
          No Cards Yet
        </Typography>
        <Typography variant="body1" color="text.secondary">
          Upload your first card to get started
        </Typography>
      </Box>
    );
  }

  return (
    <Grid container spacing={3} sx={{ p: 3 }}>
      {cards.map((card) => (
        <Grid item xs={12} sm={6} md={4} lg={3} key={card.id}>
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
            onClick={() => onCardClick(card)}
          >
            <CardMedia
              component="img"
              height="200"
              image={`/api/uploads/${card.image_path}`}
              alt={card.name}
              sx={{ objectFit: 'contain', p: 1 }}
            />
            
            <CardContent sx={{ flexGrow: 1 }}>
              <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', mb: 1 }}>
                <Typography variant="h6" component="h2" noWrap sx={{ flexGrow: 1 }}>
                  {card.name}
                </Typography>
                <Box>
                  {onEditCard && (
                    <IconButton
                      size="small"
                      onClick={(e) => {
                        e.stopPropagation();
                        onEditCard(card);
                      }}
                      aria-label="edit card"
                    >
                      <Edit fontSize="small" />
                    </IconButton>
                  )}
                  {onDeleteCard && (
                    <IconButton
                      size="small"
                      onClick={(e) => {
                        e.stopPropagation();
                        onDeleteCard(card.id);
                      }}
                      aria-label="delete card"
                    >
                      <Delete fontSize="small" />
                    </IconButton>
                  )}
                </Box>
              </Box>
              
              <Box sx={{ display: 'flex', gap: 1, mb: 1, flexWrap: 'wrap' }}>
                <Chip label={card.game_type} size="small" color="primary" />
                {card.set_name && (
                  <Chip label={card.set_name} size="small" variant="outlined" />
                )}
                {card.rarity && (
                  <Chip label={card.rarity} size="small" color="secondary" />
                )}
              </Box>
              
              {card.card_type && (
                <Typography variant="body2" color="text.secondary" noWrap>
                  {card.card_type}
                </Typography>
              )}
            </CardContent>
          </Card>
        </Grid>
      ))}
    </Grid>
  );
};

export default CardsGrid;
