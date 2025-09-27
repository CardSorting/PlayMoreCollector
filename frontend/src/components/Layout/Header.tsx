import React from 'react';
import {
  AppBar,
  Toolbar,
  Typography,
  IconButton,
  Box
} from '@mui/material';
import { CameraAlt } from '@mui/icons-material';

interface HeaderProps {
  onCameraClick?: () => void;
}

const Header: React.FC<HeaderProps> = ({ onCameraClick }) => {
  return (
    <AppBar position="static" elevation={0}>
      <Toolbar>
        <Typography variant="h6" component="div" sx={{ flexGrow: 1 }}>
          PlayMore Collector
        </Typography>
        {onCameraClick && (
          <IconButton
            color="inherit"
            onClick={onCameraClick}
            aria-label="add card"
          >
            <CameraAlt />
          </IconButton>
        )}
      </Toolbar>
    </AppBar>
  );
};

export default Header;
