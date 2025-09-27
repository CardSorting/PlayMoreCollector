import React, { useCallback, useState, useRef, useEffect } from 'react';
import { useDropzone } from 'react-dropzone';
import {
  Box,
  Typography,
  Button,
  CircularProgress,
  Alert,
  Paper,
  Tabs,
  Tab,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  IconButton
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
  const [tabValue, setTabValue] = useState(0);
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

  const handleTabChange = (_event: React.SyntheticEvent, newValue: number) => {
    setTabValue(newValue);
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
    <Box sx={{ width: '100%', maxWidth: 800, mx: 'auto', p: 3 }}>
      <Paper sx={{ p: 4, minHeight: 400 }}>
        <Tabs 
          value={tabValue} 
          onChange={handleTabChange} 
          centered
          sx={{ 
            mb: 2,
            '& .MuiTab-root': {
              fontSize: '1.1rem',
              py: 2,
              px: 3,
              minHeight: 60
            }
          }}
        >
          <Tab 
            icon={<CloudUpload sx={{ fontSize: 28 }} />} 
            label="Upload File" 
            iconPosition="start"
          />
          <Tab 
            icon={<CameraAlt sx={{ fontSize: 28 }} />} 
            label="Take Photo" 
            iconPosition="start"
          />
        </Tabs>

        {tabValue === 0 && (
          <Paper
            {...getRootProps()}
            sx={{
              p: 6,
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
              mt: 3,
              minHeight: 300,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center'
            }}
          >
            <input {...getInputProps()} />
            
            {isLoading ? (
              <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3 }}>
                <CircularProgress size={60} />
                <Typography variant="h6" color="text.secondary">
                  Processing card image...
                </Typography>
              </Box>
            ) : (
              <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3, maxWidth: 400 }}>
                <CloudUpload sx={{ fontSize: 80, color: 'primary.main' }} />
                <Typography variant="h4" component="h2" sx={{ fontWeight: 500 }}>
                  {isDragActive ? 'Drop the image here' : 'Upload Card Image'}
                </Typography>
                <Typography variant="h6" color="text.secondary" sx={{ fontWeight: 400 }}>
                  Drag & drop a card image here, or click to select
                </Typography>
                <Typography variant="body1" color="text.secondary" sx={{ opacity: 0.8 }}>
                  Supports: JPEG, PNG, GIF, BMP, WebP
                </Typography>
              </Box>
            )}
          </Paper>
        )}

        {tabValue === 1 && (
          <Box sx={{ mt: 4, textAlign: 'center' }}>
            {!cameraSupported ? (
              <Alert severity="warning" sx={{ mb: 4, p: 2 }}>
                <Typography variant="h6" sx={{ mb: 1 }}>
                  Camera Not Available
                </Typography>
                <Typography variant="body2">
                  {cameraError || 'Camera not supported on this device'}
                </Typography>
              </Alert>
            ) : (
              <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3 }}>
                <PhotoCamera sx={{ fontSize: 80, color: 'primary.main' }} />
                <Typography variant="h4" component="h2" sx={{ fontWeight: 500 }}>
                  Take a Photo
                </Typography>
                <Typography variant="h6" color="text.secondary" sx={{ fontWeight: 400, mb: 2 }}>
                  Capture your card using your device's camera
                </Typography>
                <Button
                  variant="contained"
                  startIcon={<PhotoCamera />}
                  onClick={handleCameraOpen}
                  disabled={isLoading}
                  size="large"
                  sx={{ 
                    px: 4, 
                    py: 2, 
                    fontSize: '1.1rem',
                    borderRadius: 2
                  }}
                >
                  Open Camera
                </Button>
              </Box>
            )}
          </Box>
        )}
      </Paper>

      {/* Camera Dialog */}
      <Dialog 
        open={cameraOpen} 
        onClose={handleCameraClose}
        maxWidth="lg"
        fullWidth
        PaperProps={{
          sx: { 
            backgroundColor: 'black',
            maxHeight: '90vh'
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
                  maxHeight: '70vh',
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
                  variant="body2" 
                  sx={{ 
                    color: 'rgba(255,255,255,0.8)',
                    textAlign: 'center',
                    backgroundColor: 'rgba(0,0,0,0.5)',
                    padding: '4px 8px',
                    borderRadius: '4px'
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
              startIcon={<PhotoCamera sx={{ fontSize: 28 }} />}
              onClick={capturePhoto}
              size="large"
              sx={{ 
                backgroundColor: 'white',
                color: 'black',
                px: 4,
                py: 2,
                fontSize: '1.2rem',
                borderRadius: 2,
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
