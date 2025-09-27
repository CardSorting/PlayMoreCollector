import React, { useCallback, useState, useRef, useEffect } from 'react';
import { useDropzone } from 'react-dropzone';
import {
  Box,
  Typography,
  Button,
  CircularProgress,
  Alert,
  Paper,
  Grid,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  IconButton,
  useTheme,
  useMediaQuery
} from '@mui/material';
import { CloudUpload, CameraAlt, Close, PhotoCamera } from '@mui/icons-material';
import { checkCameraSupport, checkCameraSupportSync, getCameraConstraints, canvasToFile, getCameraErrorMessage } from '../../utils/cameraUtils';

interface CardUploadProps {
  onUpload: (file: File) => void;
  isLoading?: boolean;
  error?: string | null;
}

const CardUpload: React.FC<CardUploadProps> = ({
  onUpload,
  isLoading = false,
  error = null
}) => {
  const theme = useTheme();
  const isMobile = useMediaQuery(theme.breakpoints.down('md'));
  const [cameraOpen, setCameraOpen] = useState(false);
  const [stream, setStream] = useState<MediaStream | null>(null);
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [cameraSupported, setCameraSupported] = useState(true);
  const videoRef = useRef<HTMLVideoElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);

  // Check camera support on component mount
  useEffect(() => {
    const checkSupport = async () => {
      // First do a quick sync check
      const syncCapabilities = checkCameraSupportSync();
      if (syncCapabilities.error) {
        setCameraError(syncCapabilities.error);
        setCameraSupported(false);
        return;
      }
      
      // Then do the full async check
      const capabilities = await checkCameraSupport();
      setCameraSupported(capabilities.hasCamera && capabilities.hasGetUserMedia && capabilities.isSecureContext);
      if (capabilities.error) {
        setCameraError(capabilities.error);
      }
    };
    
    checkSupport();
  }, []);

  const onDrop = useCallback((acceptedFiles: File[]) => {
    if (acceptedFiles.length > 0) {
      onUpload(acceptedFiles[0]);
    }
  }, [onUpload]);

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept: {
      'image/*': ['.jpeg', '.jpg', '.png', '.gif', '.bmp', '.webp']
    },
    multiple: false,
    disabled: isLoading
  });

  const startCamera = async () => {
    try {
      setCameraError(null);
      
      // First check if we have permissions
      if (navigator.permissions) {
        try {
          const permission = await navigator.permissions.query({ name: 'camera' as PermissionName });
          if (permission.state === 'denied') {
            setCameraError('Camera access has been denied. Please enable camera permissions in your browser settings and refresh the page.');
            return;
          }
        } catch (permError) {
          console.warn('Could not check camera permissions:', permError);
          // Continue anyway, as permission checking is not supported in all browsers
        }
      }
      
      const constraints = getCameraConstraints();
      const mediaStream = await navigator.mediaDevices.getUserMedia(constraints);
      setStream(mediaStream);
      if (videoRef.current) {
        videoRef.current.srcObject = mediaStream;
      }
    } catch (error) {
      console.error('Error accessing camera:', error);
      const errorMessage = getCameraErrorMessage(error as Error);
      setCameraError(errorMessage);
    }
  };

  const stopCamera = () => {
    if (stream) {
      stream.getTracks().forEach(track => track.stop());
      setStream(null);
    }
    if (videoRef.current) {
      videoRef.current.srcObject = null;
    }
  };

  const capturePhoto = async () => {
    if (videoRef.current && canvasRef.current) {
      const video = videoRef.current;
      const canvas = canvasRef.current;
      const context = canvas.getContext('2d');
      
      if (context) {
        // Set canvas to square dimensions (1:1 aspect ratio)
        const size = Math.min(video.videoWidth, video.videoHeight);
        canvas.width = size;
        canvas.height = size;
        
        // Calculate the center crop position
        const offsetX = (video.videoWidth - size) / 2;
        const offsetY = (video.videoHeight - size) / 2;
        
        // Draw the video frame centered and cropped to square
        context.drawImage(
          video, 
          offsetX, offsetY, size, size,  // Source rectangle (cropped)
          0, 0, size, size               // Destination rectangle (full canvas)
        );
        
        // Automatically use the captured image
        try {
          const file = await canvasToFile(canvas, 'camera-capture.jpg', 0.8);
          onUpload(file);
          setCameraOpen(false);
          stopCamera();
        } catch (error) {
          console.error('Error converting captured image:', error);
          setCameraError('Failed to process captured image');
        }
      }
    }
  };

  const handleCameraOpen = () => {
    setCameraOpen(true);
    startCamera();
  };

  const handleCameraClose = () => {
    setCameraOpen(false);
    stopCamera();
  };

  return (
    <Box sx={{ width: '100%', maxWidth: 1200, mx: 'auto', p: { xs: 2, md: 3 } }}>
      <Grid container spacing={3}>
        {/* Upload Section */}
        <Grid item xs={12} md={6}>
          <Paper 
            sx={{ 
              p: { xs: 3, md: 4 }, 
              height: '100%',
              display: 'flex',
              flexDirection: 'column',
              justifyContent: 'center',
              minHeight: { xs: 300, md: 400 }
            }}
          >
            <Box sx={{ textAlign: 'center', mb: 3 }}>
              <CloudUpload sx={{ fontSize: { xs: 60, md: 80 }, color: 'primary.main', mb: 2 }} />
              <Typography variant={isMobile ? 'h5' : 'h4'} component="h2" sx={{ fontWeight: 500, mb: 1 }}>
                Upload File
              </Typography>
              <Typography variant="body1" color="text.secondary">
                Upload an existing image of your card
              </Typography>
            </Box>
            
            <Paper
              {...getRootProps()}
              sx={{
                p: { xs: 4, md: 6 },
                textAlign: 'center',
                cursor: isLoading ? 'default' : 'pointer',
                border: '3px dashed',
                borderColor: isDragActive ? 'primary.main' : 'grey.300',
                backgroundColor: isDragActive ? 'action.hover' : 'background.paper',
                '&:hover': {
                  borderColor: 'primary.main',
                  backgroundColor: 'action.hover',
                  transform: 'translateY(-2px)',
                  boxShadow: '0 4px 12px rgba(0,0,0,0.15)'
                },
                transition: 'all 0.3s ease-in-out',
                minHeight: { xs: 200, md: 250 },
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center'
              }}
            >
              <input {...getInputProps()} />
              
              {isLoading ? (
                <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2 }}>
                  <CircularProgress size={isMobile ? 40 : 60} />
                  <Typography variant={isMobile ? 'body2' : 'h6'} color="text.secondary">
                    Processing card image...
                  </Typography>
                </Box>
              ) : (
                <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2, maxWidth: 300 }}>
                  <Typography variant={isMobile ? 'h6' : 'h5'} component="h3" sx={{ fontWeight: 500 }}>
                    {isDragActive ? 'Drop the image here' : 'Drag & Drop or Click'}
                  </Typography>
                  <Typography variant={isMobile ? 'body2' : 'body1'} color="text.secondary">
                    Select a card image from your device
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ opacity: 0.8 }}>
                    JPEG, PNG, GIF, BMP, WebP
                  </Typography>
                </Box>
              )}
            </Paper>
          </Paper>
        </Grid>

        {/* Camera Section */}
        <Grid item xs={12} md={6}>
          <Paper 
            sx={{ 
              p: { xs: 3, md: 4 }, 
              height: '100%',
              display: 'flex',
              flexDirection: 'column',
              justifyContent: 'center',
              minHeight: { xs: 300, md: 400 }
            }}
          >
            <Box sx={{ textAlign: 'center', mb: 3 }}>
              <CameraAlt sx={{ fontSize: { xs: 60, md: 80 }, color: 'primary.main', mb: 2 }} />
              <Typography variant={isMobile ? 'h5' : 'h4'} component="h2" sx={{ fontWeight: 500, mb: 1 }}>
                Take Photo
              </Typography>
              <Typography variant="body1" color="text.secondary">
                Capture your card using your camera
              </Typography>
            </Box>

            <Box sx={{ textAlign: 'center' }}>
              {!cameraSupported ? (
                <Alert severity="warning" sx={{ mb: 3, p: 2 }}>
                  <Typography variant={isMobile ? 'body2' : 'h6'} sx={{ mb: 1 }}>
                    Camera Not Available
                  </Typography>
                  <Typography variant="caption">
                    {cameraError || 'Camera not supported on this device'}
                  </Typography>
                </Alert>
              ) : (
                <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3 }}>
                  <Button
                    variant="contained"
                    startIcon={<PhotoCamera sx={{ fontSize: { xs: 24, md: 28 } }} />}
                    onClick={handleCameraOpen}
                    disabled={isLoading}
                    size="large"
                    sx={{ 
                      px: { xs: 3, md: 4 }, 
                      py: { xs: 1.5, md: 2 }, 
                      fontSize: { xs: '1rem', md: '1.1rem' },
                      borderRadius: 2,
                      width: { xs: '100%', sm: 'auto' },
                      maxWidth: { xs: 300, sm: 'none' }
                    }}
                  >
                    Open Camera
                  </Button>
                  <Typography variant={isMobile ? 'caption' : 'body2'} color="text.secondary" sx={{ opacity: 0.8 }}>
                    Perfect for capturing new cards
                  </Typography>
                </Box>
              )}
            </Box>
          </Paper>
        </Grid>
      </Grid>

      {/* Camera Dialog */}
      <Dialog 
        open={cameraOpen} 
        onClose={handleCameraClose}
        maxWidth={isMobile ? false : "lg"}
        fullWidth
        fullScreen={isMobile}
        PaperProps={{
          sx: { 
            backgroundColor: 'black',
            maxHeight: isMobile ? '100vh' : '90vh',
            margin: isMobile ? 0 : 'auto'
          }
        }}
      >
        <DialogTitle sx={{ 
          display: 'flex', 
          justifyContent: 'space-between', 
          alignItems: 'center',
          color: 'white'
        }}>
          <Typography variant="h6">Take Photo</Typography>
          <IconButton onClick={handleCameraClose} sx={{ color: 'white' }}>
            <Close />
          </IconButton>
        </DialogTitle>
        
        <DialogContent sx={{ p: 0, position: 'relative' }}>
          {cameraError ? (
            <Box sx={{ p: 3, textAlign: 'center' }}>
              <Alert severity="error" sx={{ mb: 2 }}>
                {cameraError}
              </Alert>
              <Button
                variant="outlined"
                onClick={startCamera}
                sx={{ 
                  borderColor: 'white',
                  color: 'white',
                  '&:hover': {
                    borderColor: 'grey.300',
                    backgroundColor: 'rgba(255,255,255,0.1)'
                  }
                }}
              >
                Try Again
              </Button>
            </Box>
          ) : (
            <Box sx={{ position: 'relative', width: '100%', display: 'flex', justifyContent: 'center' }}>
              <video
                ref={videoRef}
                autoPlay
                playsInline
                muted
                style={{
                  width: 'auto',
                  height: 'auto',
                  maxWidth: '100%',
                  maxHeight: isMobile ? '60vh' : '70vh',
                  display: stream ? 'block' : 'none',
                  aspectRatio: '1/1',
                  objectFit: 'cover'
                }}
              />
              <canvas
                ref={canvasRef}
                style={{ display: 'none' }}
              />
              {/* Camera overlay for better card framing */}
              <Box
                sx={{
                  position: 'absolute',
                  top: '50%',
                  left: '50%',
                  transform: 'translate(-50%, -50%)',
                  width: '80%',
                  height: '80%',
                  border: '2px dashed rgba(255,255,255,0.8)',
                  borderRadius: '8px',
                  pointerEvents: 'none',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center'
                }}
              >
                <Typography 
                  variant={isMobile ? 'caption' : 'body2'}
                  sx={{ 
                    color: 'rgba(255,255,255,0.8)',
                    textAlign: 'center',
                    backgroundColor: 'rgba(0,0,0,0.5)',
                    padding: isMobile ? '2px 6px' : '4px 8px',
                    borderRadius: '4px',
                    fontSize: isMobile ? '0.75rem' : '0.875rem'
                  }}
                >
                  Frame your card here
                </Typography>
              </Box>
            </Box>
          )}
        </DialogContent>
        
        <DialogActions sx={{ 
          justifyContent: 'center', 
          p: 2,
          backgroundColor: 'rgba(0,0,0,0.8)'
        }}>
          {!cameraError && (
            <Button
              variant="contained"
              startIcon={<PhotoCamera sx={{ fontSize: isMobile ? 24 : 28 }} />}
              onClick={capturePhoto}
              size="large"
              sx={{ 
                backgroundColor: 'white',
                color: 'black',
                px: isMobile ? 3 : 4,
                py: isMobile ? 1.5 : 2,
                fontSize: isMobile ? '1rem' : '1.2rem',
                borderRadius: 2,
                width: isMobile ? '100%' : 'auto',
                maxWidth: isMobile ? 300 : 'none',
                '&:hover': {
                  backgroundColor: 'grey.100'
                }
              }}
            >
              Capture Photo
            </Button>
          )}
        </DialogActions>
      </Dialog>
      
      {error && (
        <Alert severity="error" sx={{ mt: 2 }}>
          {error}
        </Alert>
      )}
    </Box>
  );
};

export default CardUpload;
