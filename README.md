# PlayMore Collector

A modern web application for collecting and organizing trading cards with AI-powered card recognition. This project has been converted from Flutter to a React/TypeScript frontend with FastAPI backend.

## Features

- **Collection Management**: Create, organize, and manage trading card collections
- **AI-Powered Card Recognition**: Upload card images and automatically extract card information using Moondream AI
- **Multiple Game Support**: Support for Magic: The Gathering, Pokémon TCG, Yu-Gi-Oh!, and other card games
- **Modern Web Interface**: Beautiful, responsive UI built with React and Material-UI
- **RESTful API**: FastAPI backend with comprehensive endpoints

## Tech Stack

### Backend
- **FastAPI**: Modern, fast web framework for building APIs
- **SQLAlchemy**: SQL toolkit and ORM
- **PostgreSQL/SQLite**: Database (configurable)
- **Moondream AI**: AI-powered card recognition and OCR
- **Python 3.8+**

### Frontend
- **React 18**: Modern React with hooks
- **TypeScript**: Type-safe JavaScript
- **Vite**: Fast build tool and development server
- **Material-UI**: Beautiful React components
- **Axios**: HTTP client for API communication
- **React Router**: Client-side routing

## Project Structure

```
PlayMoreCollector/
├── backend/                 # FastAPI backend
│   ├── app/
│   │   ├── models.py       # Database models
│   │   ├── schemas.py      # Pydantic schemas
│   │   ├── routers/        # API routes
│   │   ├── services/       # Business logic
│   │   └── main.py         # FastAPI app
│   ├── requirements.txt    # Python dependencies
│   └── run.py             # Development server
├── frontend/               # React frontend
│   ├── src/
│   │   ├── components/     # React components
│   │   ├── pages/         # Page components
│   │   ├── services/      # API client
│   │   ├── types/         # TypeScript types
│   │   └── contexts/      # React contexts
│   ├── package.json       # Node dependencies
│   └── tsconfig.json      # TypeScript config
└── README.md              # This file
```

## Setup Instructions

### Prerequisites

- Python 3.8 or higher
- Node.js 16 or higher
- npm or yarn
- `lsof` command (for port management)

### Quick Start (Recommended)

1. **Run the automated setup script:**
   ```bash
   ./setup.sh
   ```

2. **Start all services with one command:**
   ```bash
   ./start.sh
   ```

3. **Access the application:**
   - Web App: http://localhost:3000
   - API Docs: http://localhost:8000/docs

### Manual Setup

#### Backend Setup

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```

2. Create a virtual environment:
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows: venv\Scripts\activate
   ```

3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

4. Set up environment variables:
   ```bash
   cp env.example .env
   # Edit .env with your configuration
   ```

5. Run the backend server:
   ```bash
   python run.py
   ```

#### Frontend Setup

1. Navigate to the frontend directory:
   ```bash
   cd frontend
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Set up environment variables:
   ```bash
   cp env.example .env
   # Edit .env with your API URL
   ```

4. Start the development server:
   ```bash
   npm run dev
   ```

## API Documentation

Once the backend is running, you can access the interactive API documentation at:
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

## Key Features Implementation

### Collections Management
- Create, read, update, delete collections
- Track card counts automatically
- Support for different game types

### Card Recognition
- Upload card images via drag-and-drop or file picker
- AI-powered text extraction using Moondream
- Automatic card data parsing and validation
- Support for multiple card game formats

### Game-Specific Support
- Extensible architecture for different card games
- Game-specific field validation
- Custom parsing rules per game type

## Environment Variables

### Backend (.env)
```env
DATABASE_URL=sqlite:///./play_more_collector.db
MOONDREAM_API_KEY=your_moondream_api_key_here
MOONDREAM_BASE_URL=https://api.moondream.ai
SECRET_KEY=your_secret_key_here
CORS_ORIGINS=["http://localhost:3000"]
```

### Frontend (.env)
```env
VITE_API_URL=http://localhost:8000
```

## Service Management Scripts

The project includes comprehensive management scripts for easy service control:

### Start Services
```bash
./start.sh [command]
```

**Commands:**
- `start` - Start all services (default)
- `stop` - Stop all services
- `restart` - Restart all services
- `status` - Show service status
- `logs` - Show logs [backend|frontend|both]
- `cleanup` - Clean up ports and processes
- `setup` - Setup environment

### Stop Services
```bash
./stop.sh [backend|frontend|all]
```

### Monitor Services
```bash
./monitor.sh [command]
```

**Commands:**
- `status` - Show detailed service status (default)
- `monitor` - Monitor services continuously
- `backend` - Check backend health only
- `frontend` - Check frontend health only
- `logs [n]` - Show recent monitor logs

### Examples
```bash
# Start all services
./start.sh

# Check status
./start.sh status

# View backend logs
./start.sh logs backend

# Stop all services
./stop.sh

# Monitor services continuously
./monitor.sh monitor
```

## Development

### Backend Development
- The backend uses FastAPI with automatic reloading
- Database migrations are handled automatically
- API endpoints are documented with OpenAPI/Swagger
- Managed by startup scripts with PID tracking

### Frontend Development
- Uses Vite with TypeScript for fast development
- Hot module replacement (HMR) enabled
- Material-UI for consistent design
- Built-in proxy for API requests
- Managed by startup scripts with PID tracking

## Deployment

### Backend Deployment
1. Set up a production database (PostgreSQL recommended)
2. Configure environment variables for production
3. Use a WSGI server like Gunicorn with Uvicorn workers

### Frontend Deployment
1. Build the production bundle:
   ```bash
   npm run build
   ```
2. Serve the build folder with a web server (nginx, Apache, etc.)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Migration from Flutter

This project was successfully converted from a Flutter mobile app to a web application. Key changes include:

- **Database**: SQLite (Flutter) → SQLAlchemy with PostgreSQL/SQLite (Web)
- **State Management**: Provider (Flutter) → React Context (Web)
- **UI Framework**: Material Design (Flutter) → Material-UI (React)
- **HTTP Client**: http package (Flutter) → Axios (React)
- **Image Handling**: image_picker (Flutter) → react-dropzone (React)

The core functionality remains the same, with improved web-specific features like drag-and-drop file uploads and responsive design.