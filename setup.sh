#!/bin/bash

# PlayMore Collector Setup Script
echo "🎮 Setting up PlayMore Collector..."

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo "❌ Python 3 is required but not installed."
    exit 1
fi

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo "❌ Node.js is required but not installed."
    exit 1
fi

echo "✅ Prerequisites check passed"

# Setup Backend
echo "🔧 Setting up backend..."
cd backend

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Copy environment file
if [ ! -f .env ]; then
    cp env.example .env
    echo "📝 Backend environment file created. Please edit .env with your API keys."
fi

cd ..

# Setup Frontend
echo "🔧 Setting up frontend..."
cd frontend

# Install dependencies
npm install

# Copy environment file
if [ ! -f .env ]; then
    cp env.example .env
    echo "📝 Frontend environment file created."
fi

cd ..

echo "✅ Setup complete!"
echo ""
echo "🚀 To start the application:"
echo "1. Backend: cd backend && source venv/bin/activate && python run.py"
echo "2. Frontend: cd frontend && npm run dev"
echo ""
echo "📚 Don't forget to:"
echo "- Configure your Moondream API key in backend/.env"
echo "- Visit http://localhost:8000/docs for API documentation"
echo "- Visit http://localhost:3000 for the web application"
