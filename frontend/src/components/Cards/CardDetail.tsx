import React from 'react';
import {
  Card,
  CardContent,
  CardMedia,
  Typography,
  Box,
  Chip,
  Grid,
  Divider
} from '@mui/material';
import { TradingCard } from '../../types';

interface CardDetailProps {
  card: TradingCard;
}

const CardDetail: React.FC<CardDetailProps> = ({ card }) => {
  const getGameSpecificData = () => {
    if (!card.game_specific_data) return {};
    
    try {
      const urlParams = new URLSearchParams(card.game_specific_data);
      const data: Record<string, string> = {};
      urlParams.forEach((value, key) => {
        data[key] = value;
      });
      return data;
    } catch {
      return {};
    }
  };

  const gameSpecificData = getGameSpecificData();

  return (
    <Card sx={{ maxWidth: 800, mx: 'auto', boxShadow: 3 }}>
      <CardMedia
        component="img"
        height="500"
        image={`/api/uploads/${card.image_path}`}
        alt={card.name}
        sx={{ objectFit: 'contain', p: 3 }}
      />
      
      <CardContent>
        <Typography variant="h4" component="h1" gutterBottom>
          {card.name}
        </Typography>
        
        <Box sx={{ display: 'flex', gap: 1, mb: 2 }}>
          <Chip label={card.game_type} color="primary" />
          {card.set_name && <Chip label={card.set_name} variant="outlined" />}
          {card.rarity && <Chip label={card.rarity} color="secondary" />}
        </Box>
        
        <Grid container spacing={2}>
          {card.card_type && (
            <Grid item xs={6}>
              <Typography variant="subtitle2" color="text.secondary">
                Type
              </Typography>
              <Typography variant="body1">
                {card.card_type}
              </Typography>
            </Grid>
          )}
          
          {card.date_added && (
            <Grid item xs={6}>
              <Typography variant="subtitle2" color="text.secondary">
                Date Added
              </Typography>
              <Typography variant="body1">
                {new Date(card.date_added).toLocaleDateString()}
              </Typography>
            </Grid>
          )}
        </Grid>
        
        {Object.keys(gameSpecificData).length > 0 && (
          <>
            <Divider sx={{ my: 2 }} />
            <Typography variant="h6" gutterBottom>
              Game-Specific Data
            </Typography>
            <Grid container spacing={2}>
              {Object.entries(gameSpecificData).map(([key, value]) => (
                <Grid item xs={6} key={key}>
                  <Typography variant="subtitle2" color="text.secondary">
                    {key.replace(/([A-Z])/g, ' $1').replace(/^./, str => str.toUpperCase())}
                  </Typography>
                  <Typography variant="body1">
                    {value}
                  </Typography>
                </Grid>
              ))}
            </Grid>
          </>
        )}
        
        {card.description && (
          <>
            <Divider sx={{ my: 2 }} />
            <Typography variant="h6" gutterBottom>
              Description
            </Typography>
            <Typography variant="body1">
              {card.description}
            </Typography>
          </>
        )}
        
        {card.extracted_text && (
          <>
            <Divider sx={{ my: 2 }} />
            <Typography variant="h6" gutterBottom>
              Extracted Text
            </Typography>
            <Typography 
              variant="body2" 
              sx={{ 
                fontFamily: 'monospace',
                backgroundColor: 'grey.50',
                p: 2,
                borderRadius: 1
              }}
            >
              {card.extracted_text}
            </Typography>
          </>
        )}
      </CardContent>
    </Card>
  );
};

export default CardDetail;
