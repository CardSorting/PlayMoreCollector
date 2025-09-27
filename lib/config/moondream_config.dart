/// Configuration for Moondream API
/// 
/// To use this app, you need to:
/// 1. Go to https://console.moondream.ai/
/// 2. Create a free account (no credit card required)
/// 3. Get your API key
/// 4. Add your API key to the .env file as MOONDREAM_API_KEY=your_key_here
/// 
/// The free tier includes generous usage limits for personal use.
class MoondreamConfig {
  // Fallback placeholder if environment variable is not set
  static const String placeholderApiKey = 'YOUR_MOONDREAM_API_KEY';
  
  // Moondream API endpoints
  static const String baseUrl = 'https://api.moondream.ai/v1';
  static const String ocrEndpoint = '/ocr';
  static const String queryEndpoint = '/query';
  
  // Headers
  static const String authHeaderName = 'X-Moondream-Auth';
}
