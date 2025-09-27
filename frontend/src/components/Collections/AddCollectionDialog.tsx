import React, { useState } from 'react';
import {
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  Button,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  Box
} from '@mui/material';
import { CollectionCreate, CardGameType } from '../../types';

interface AddCollectionDialogProps {
  open: boolean;
  onClose: () => void;
  onSubmit: (collection: CollectionCreate) => void;
  gameTypes: Array<{ id: string; display_name: string }>;
}

const AddCollectionDialog: React.FC<AddCollectionDialogProps> = ({
  open,
  onClose,
  onSubmit,
  gameTypes
}) => {
  const [formData, setFormData] = useState<CollectionCreate>({
    name: '',
    description: '',
    preferred_game_type: CardGameType.MAGIC_THE_GATHERING
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (formData.name.trim()) {
      onSubmit(formData);
      setFormData({
        name: '',
        description: '',
        preferred_game_type: CardGameType.MAGIC_THE_GATHERING
      });
      onClose();
    }
  };

  const handleChange = (field: keyof CollectionCreate) => (
    event: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement> | any
  ) => {
    setFormData(prev => ({
      ...prev,
      [field]: event.target.value
    }));
  };

  return (
    <Dialog open={open} onClose={onClose} maxWidth="sm" fullWidth>
      <DialogTitle>Create New Collection</DialogTitle>
      <form onSubmit={handleSubmit}>
        <DialogContent>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2, pt: 1 }}>
            <TextField
              label="Collection Name"
              value={formData.name}
              onChange={handleChange('name')}
              required
              fullWidth
              autoFocus
            />
            
            <TextField
              label="Description (Optional)"
              value={formData.description || ''}
              onChange={handleChange('description')}
              fullWidth
              multiline
              rows={3}
            />
            
            <FormControl fullWidth>
              <InputLabel>Preferred Game Type</InputLabel>
              <Select
                value={formData.preferred_game_type || CardGameType.MAGIC_THE_GATHERING}
                onChange={handleChange('preferred_game_type')}
                label="Preferred Game Type"
              >
                {gameTypes.map((gameType) => (
                  <MenuItem key={gameType.id} value={gameType.id}>
                    {gameType.display_name}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>
          </Box>
        </DialogContent>
        
        <DialogActions>
          <Button onClick={onClose}>Cancel</Button>
          <Button type="submit" variant="contained">
            Create Collection
          </Button>
        </DialogActions>
      </form>
    </Dialog>
  );
};

export default AddCollectionDialog;
