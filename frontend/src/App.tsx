import { BrowserRouter as Router, Routes, Route } from 'react-router-dom';
import { ThemeProvider, createTheme } from '@mui/material/styles';
import { CssBaseline, Box } from '@mui/material';
import { AppProvider } from './contexts/AppContext';
import HomePage from './pages/HomePage';
import CollectionPage from './pages/CollectionPage';
import SimpleUploadPage from './pages/SimpleUploadPage';
import CardDetailPage from './pages/CardDetailPage';

const theme = createTheme({
  palette: {
    primary: {
      main: '#1976d2',
    },
    secondary: {
      main: '#dc004e',
    },
  },
  components: {
    MuiCard: {
      styleOverrides: {
        root: {
          borderRadius: 12,
        },
      },
    },
    MuiButton: {
      styleOverrides: {
        root: {
          borderRadius: 8,
        },
      },
    },
  },
});

function App() {
  return (
    <ThemeProvider theme={theme}>
      <CssBaseline />
      <AppProvider>
        <Router>
          <Box sx={{ display: 'flex', flexDirection: 'column', minHeight: '100vh' }}>
            <Routes>
              <Route path="/" element={<HomePage />} />
              <Route path="/collections/:slug" element={<CollectionPage />} />
              <Route path="/upload" element={<SimpleUploadPage />} />
              <Route path="/cards/:cardId" element={<CardDetailPage />} />
            </Routes>
          </Box>
        </Router>
      </AppProvider>
    </ThemeProvider>
  );
}

export default App;
