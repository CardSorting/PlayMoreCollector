/**
 * Utility functions for camera access and management
 */

export interface CameraCapabilities {
  hasCamera: boolean;
  hasGetUserMedia: boolean;
  isSecureContext: boolean;
  error?: string;
}

/**
 * Check if the browser supports camera access (async version)
 */
export const checkCameraSupport = async (): Promise<CameraCapabilities> => {
  const capabilities: CameraCapabilities = {
    hasCamera: false,
    hasGetUserMedia: false,
    isSecureContext: false
  };

  // Check if we're in a secure context (HTTPS or localhost)
  capabilities.isSecureContext = window.isSecureContext || 
    window.location.hostname === 'localhost' || 
    window.location.hostname === '127.0.0.1' ||
    window.location.hostname.startsWith('192.168.') ||
    window.location.hostname.startsWith('10.') ||
    window.location.hostname.startsWith('172.');

  // Check if getUserMedia is available
  capabilities.hasGetUserMedia = !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);

  // Check if we have any video input devices
  if (navigator.mediaDevices && navigator.mediaDevices.enumerateDevices) {
    try {
      const devices = await navigator.mediaDevices.enumerateDevices();
      capabilities.hasCamera = devices.some(device => device.kind === 'videoinput');
    } catch (error) {
      console.warn('Error enumerating devices:', error);
      capabilities.hasCamera = false;
    }
  }

  // Determine error message
  if (!capabilities.isSecureContext) {
    capabilities.error = 'Camera access requires HTTPS or localhost';
  } else if (!capabilities.hasGetUserMedia) {
    capabilities.error = 'Camera access not supported by this browser';
  } else if (!capabilities.hasCamera) {
    capabilities.error = 'No camera detected on this device';
  }

  return capabilities;
};

/**
 * Check if the browser supports camera access (sync version for initial check)
 */
export const checkCameraSupportSync = (): CameraCapabilities => {
  const capabilities: CameraCapabilities = {
    hasCamera: true, // Assume true initially, will be checked async
    hasGetUserMedia: false,
    isSecureContext: false
  };

  // Check if we're in a secure context (HTTPS or localhost)
  capabilities.isSecureContext = window.isSecureContext || 
    window.location.hostname === 'localhost' || 
    window.location.hostname === '127.0.0.1' ||
    window.location.hostname.startsWith('192.168.') ||
    window.location.hostname.startsWith('10.') ||
    window.location.hostname.startsWith('172.');

  // Check if getUserMedia is available
  capabilities.hasGetUserMedia = !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);

  // Determine error message
  if (!capabilities.isSecureContext) {
    capabilities.error = 'Camera access requires HTTPS or localhost';
  } else if (!capabilities.hasGetUserMedia) {
    capabilities.error = 'Camera access not supported by this browser';
  }

  return capabilities;
};

/**
 * Get optimal camera constraints for card photography
 */
export const getCameraConstraints = (): MediaStreamConstraints => {
  return {
    video: {
      facingMode: 'environment', // Prefer back camera on mobile
      width: { ideal: 1024, min: 640 },
      height: { ideal: 1024, min: 640 },
      aspectRatio: { ideal: 1.0 } // 1:1 aspect ratio for square cards
    }
  };
};

/**
 * Convert canvas to File object
 */
export const canvasToFile = (
  canvas: HTMLCanvasElement, 
  filename: string = 'camera-capture.jpg', 
  quality: number = 0.8
): Promise<File> => {
  return new Promise((resolve, reject) => {
    canvas.toBlob((blob) => {
      if (blob) {
        const file = new File([blob], filename, { type: 'image/jpeg' });
        resolve(file);
      } else {
        reject(new Error('Failed to convert canvas to blob'));
      }
    }, 'image/jpeg', quality);
  });
};

/**
 * Get user-friendly error message for camera errors
 */
export const getCameraErrorMessage = (error: Error): string => {
  const errorName = error.name;
  
  switch (errorName) {
    case 'NotAllowedError':
      return 'Camera access denied. Please allow camera permissions and try again.';
    case 'NotFoundError':
      return 'No camera found on this device.';
    case 'NotReadableError':
      return 'Camera is already in use by another application.';
    case 'OverconstrainedError':
      return 'Camera constraints cannot be satisfied.';
    case 'SecurityError':
      return 'Camera access blocked due to security restrictions.';
    case 'TypeError':
      return 'Camera access not supported on this device.';
    default:
      return `Camera error: ${error.message}`;
  }
};
