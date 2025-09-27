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
  const [capturedImage, setCapturedImage] = useState<string | null>(null);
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
    setCapturedImage(null);
  };

  const capturePhoto = () => {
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
        
        const imageDataUrl = canvas.toDataURL('image/jpeg', 0.8);
        setCapturedImage(imageDataUrl);
      }
    }
  };

  const useCapturedImage = async () => {
    if (capturedImage && canvasRef.current) {
      try {
        const file = await canvasToFile(canvasRef.current, 'camera-capture.jpg', 0.8);
        onUpload(file);
        setCameraOpen(false);
        stopCamera();
      } catch (error) {
        console.error('Error converting captured image:', error);
        setCameraError('Failed to process captured image');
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
    <Box sx={{ width: '100%', maxWidth: 500, mx: 'auto', p: 2 }}>
      <Paper sx={{ p: 2 }}>
        <Tabs value={tabValue} onChange={handleTabChange} centered>
          <Tab 
            icon={<CloudUpload />} 
            label="Upload File" 
            iconPosition="start"
          />
          <Tab 
            icon={<CameraAlt />} 
            label="Take Photo" 
            iconPosition="start"
          />
        </Tabs>

        {tabValue === 0 && (
          <Paper
            {...getRootProps()}
            sx={{
              p: 4,
              textAlign: 'center',
              cursor: isLoading ? 'default' : 'pointer',
              border: '2px dashed',
              borderColor: isDragActive ? 'primary.main' : 'grey.300',
              backgroundColor: isDragActive ? 'action.hover' : 'background.paper',
              '&:hover': {
                borderColor: 'primary.main',
                backgroundColor: 'action.hover'
              },
              transition: 'all 0.2s ease-in-out',
              mt: 2
            }}
          >
            <input {...getInputProps()} />
            
            {isLoading ? (
              <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2 }}>
                <CircularProgress />
                <Typography variant="body2" color="text.secondary">
                  Processing card image...
                </Typography>
              </Box>
            ) : (
              <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2 }}>
                <CloudUpload sx={{ fontSize: 48, color: 'primary.main' }} />
                <Typography variant="h6">
                  {isDragActive ? 'Drop the image here' : 'Upload Card Image'}
                </Typography>
                <Typography variant="body2" color="text.secondary">
                  Drag & drop a card image here, or click to select
                </Typography>
                <Typography variant="caption" color="text.secondary">
                  Supports: JPEG, PNG, GIF, BMP, WebP
                </Typography>
              </Box>
            )}
          </Paper>
        )}

        {tabValue === 1 && (
          <Box sx={{ mt: 2, textAlign: 'center' }}>
            {!cameraSupported ? (
              <Alert severity="warning" sx={{ mb: 2 }}>
                {cameraError || 'Camera not supported on this device'}
              </Alert>
            ) : (
              <Button
                variant="contained"
                startIcon={<PhotoCamera />}
                onClick={handleCameraOpen}
                disabled={isLoading}
                size="large"
                sx={{ mb: 2 }}
              >
                Open Camera
              </Button>
            )}
            <Typography variant="body2" color="text.secondary">
              Take a photo of your card using your device's camera
            </Typography>
          </Box>
        )}
      </Paper>

      {/* Camera Dialog */}
      <Dialog 
        open={cameraOpen} 
        onClose={handleCameraClose}
        maxWidth="md"
        fullWidth
        PaperProps={{
          sx: { backgroundColor: 'black' }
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
          ) : !capturedImage ? (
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
          ) : (
            <Box sx={{ textAlign: 'center', display: 'flex', justifyContent: 'center' }}>
              <img
                src={capturedImage}
                alt="Captured"
                style={{
                  maxWidth: '100%',
                  maxHeight: '70vh',
                  objectFit: 'contain',
                  aspectRatio: '1/1',
                  borderRadius: '8px',
                  border: '2px solid rgba(255,255,255,0.3)'
                }}
              />
            </Box>
          )}
        </DialogContent>
        
        <DialogActions sx={{ 
          justifyContent: 'center', 
          p: 2,
          backgroundColor: 'rgba(0,0,0,0.8)'
        }}>
          {!cameraError && !capturedImage && (
            <Button
              variant="contained"
              startIcon={<PhotoCamera />}
              onClick={capturePhoto}
              size="large"
              sx={{ 
                backgroundColor: 'white',
                color: 'black',
                '&:hover': {
                  backgroundColor: 'grey.100'
                }
              }}
            >
              Capture Photo
            </Button>
          )}
          {!cameraError && capturedImage && (
            <Box sx={{ display: 'flex', gap: 2 }}>
              <Button
                variant="outlined"
                onClick={async () => {
                  setCapturedImage(null);
                  // Stop current stream and restart camera to ensure it's working
                  stopCamera();
                  // Small delay to ensure stream is properly stopped
                  setTimeout(() => {
                    startCamera();
                  }, 100);
                }}
                sx={{ 
                  borderColor: 'white',
                  color: 'white',
                  '&:hover': {
                    borderColor: 'grey.300',
                    backgroundColor: 'rgba(255,255,255,0.1)'
                  }
                }}
              >
                Retake
              </Button>
              <Button
                variant="contained"
                onClick={useCapturedImage}
                sx={{ 
                  backgroundColor: 'white',
                  color: 'black',
                  '&:hover': {
                    backgroundColor: 'grey.100'
                  }
                }}
              >
                Use Photo
              </Button>
            </Box>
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
