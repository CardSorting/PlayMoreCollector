#!/bin/bash

# PlayMore Collector - Startup and Management Script
# This script handles port cleanup, process management, and graceful shutdown

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
BACKEND_PORT=8000
FRONTEND_PORT=3000
BACKEND_DIR="backend"
FRONTEND_DIR="frontend"
BACKEND_PID_FILE=".backend.pid"
FRONTEND_PID_FILE=".frontend.pid"
LOG_DIR="logs"

# Create logs directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if a port is in use
check_port() {
    local port=$1
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0  # Port is in use
    else
        return 1  # Port is free
    fi
}

# Function to get PID using a port
get_pid_by_port() {
    local port=$1
    lsof -ti:$port 2>/dev/null || echo ""
}

# Function to kill process by PID
kill_process() {
    local pid=$1
    local service_name=$2
    
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        print_status "Stopping $service_name (PID: $pid)..."
        kill "$pid"
        
        # Wait for graceful shutdown
        local count=0
        while kill -0 "$pid" 2>/dev/null && [ $count -lt 10 ]; do
            sleep 1
            count=$((count + 1))
        done
        
        # Force kill if still running
        if kill -0 "$pid" 2>/dev/null; then
            print_warning "Force killing $service_name..."
            kill -9 "$pid"
        fi
        
        print_success "$service_name stopped"
    fi
}

# Function to cleanup ports
cleanup_ports() {
    print_status "Cleaning up ports $BACKEND_PORT and $FRONTEND_PORT..."
    
    # Kill all processes on backend port
    local backend_pids=$(lsof -ti:$BACKEND_PORT 2>/dev/null || echo "")
    if [ -n "$backend_pids" ]; then
        print_status "Killing backend processes: $backend_pids"
        for pid in $backend_pids; do
            kill_process "$pid" "Backend"
        done
    fi
    
    # Kill all processes on frontend port
    local frontend_pids=$(lsof -ti:$FRONTEND_PORT 2>/dev/null || echo "")
    if [ -n "$frontend_pids" ]; then
        print_status "Killing frontend processes: $frontend_pids"
        for pid in $frontend_pids; do
            kill_process "$pid" "Frontend"
        done
    fi
    
    # Clean up PID files
    [ -f "$BACKEND_PID_FILE" ] && rm -f "$BACKEND_PID_FILE"
    [ -f "$FRONTEND_PID_FILE" ] && rm -f "$FRONTEND_PID_FILE"
    
    print_success "Port cleanup completed"
}

# Function to start backend
start_backend() {
    print_status "Starting backend server..."
    
    if check_port $BACKEND_PORT; then
        print_warning "Port $BACKEND_PORT is already in use"
        return 1
    fi
    
    if [ ! -d "$BACKEND_DIR" ]; then
        print_error "Backend directory not found: $BACKEND_DIR"
        return 1
    fi
    
    cd "$BACKEND_DIR"
    
    # Check if virtual environment exists
    if [ ! -d "venv" ]; then
        print_status "Creating Python virtual environment..."
        python3 -m venv venv
    fi
    
    # Activate virtual environment and install dependencies
    print_status "Activating virtual environment and installing dependencies..."
    source venv/bin/activate
    pip install -r requirements.txt >/dev/null 2>&1
    
    # Start backend server
    print_status "Starting FastAPI server on port $BACKEND_PORT..."
    nohup python run.py > "../$LOG_DIR/backend.log" 2>&1 &
    local backend_pid=$!
    echo $backend_pid > "../$BACKEND_PID_FILE"
    
    cd ..
    
    # Wait for backend to start
    local count=0
    while ! check_port $BACKEND_PORT && [ $count -lt 30 ]; do
        sleep 1
        count=$((count + 1))
    done
    
    if check_port $BACKEND_PORT; then
        print_success "Backend server started successfully (PID: $backend_pid)"
        return 0
    else
        print_error "Backend server failed to start"
        return 1
    fi
}

# Function to start frontend
start_frontend() {
    print_status "Starting frontend development server..."
    
    if check_port $FRONTEND_PORT; then
        print_warning "Port $FRONTEND_PORT is already in use"
        return 1
    fi
    
    if [ ! -d "$FRONTEND_DIR" ]; then
        print_error "Frontend directory not found: $FRONTEND_DIR"
        return 1
    fi
    
    cd "$FRONTEND_DIR"
    
    # Check if node_modules exists
    if [ ! -d "node_modules" ]; then
        print_status "Installing frontend dependencies..."
        npm install >/dev/null 2>&1
    fi
    
    # Start frontend server
    print_status "Starting Vite development server on port $FRONTEND_PORT..."
    nohup npm run dev > "../$LOG_DIR/frontend.log" 2>&1 &
    local frontend_pid=$!
    echo $frontend_pid > "../$FRONTEND_PID_FILE"
    
    cd ..
    
    # Wait for frontend to start
    local count=0
    while ! check_port $FRONTEND_PORT && [ $count -lt 30 ]; do
        sleep 1
        count=$((count + 1))
    done
    
    if check_port $FRONTEND_PORT; then
        print_success "Frontend server started successfully (PID: $frontend_pid)"
        return 0
    else
        print_error "Frontend server failed to start"
        return 1
    fi
}

# Function to stop services
stop_services() {
    print_status "Stopping PlayMore Collector services..."
    
    # Stop backend
    if [ -f "$BACKEND_PID_FILE" ]; then
        local backend_pid=$(cat "$BACKEND_PID_FILE")
        kill_process "$backend_pid" "Backend"
        rm -f "$BACKEND_PID_FILE"
    fi
    
    # Stop frontend
    if [ -f "$FRONTEND_PID_FILE" ]; then
        local frontend_pid=$(cat "$FRONTEND_PID_FILE")
        kill_process "$frontend_pid" "Frontend"
        rm -f "$FRONTEND_PID_FILE"
    fi
    
    # Additional cleanup
    cleanup_ports
    
    print_success "All services stopped"
}

# Function to get local IP address
get_local_ip() {
    local ip=""
    
    # Try different methods to get the local IP
    if command -v ifconfig >/dev/null 2>&1; then
        ip=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
    fi
    
    if [ -z "$ip" ] && command -v ip >/dev/null 2>&1; then
        ip=$(ip route get 1 | awk '{print $NF;exit}')
    fi
    
    echo "$ip"
}

# Function to show status
show_status() {
    print_status "PlayMore Collector Service Status:"
    echo
    
    # Backend status
    if check_port $BACKEND_PORT; then
        local backend_pid=$(get_pid_by_port $BACKEND_PORT)
        print_success "Backend: Running (PID: $backend_pid, Port: $BACKEND_PORT)"
    else
        print_error "Backend: Not running"
    fi
    
    # Frontend status
    if check_port $FRONTEND_PORT; then
        local frontend_pid=$(get_pid_by_port $FRONTEND_PORT)
        print_success "Frontend: Running (PID: $frontend_pid, Port: $FRONTEND_PORT)"
    else
        print_error "Frontend: Not running"
    fi
    
    echo
    print_status "Access URLs:"
    echo "  Backend API: http://localhost:$BACKEND_PORT"
    echo "  API Docs: http://localhost:$BACKEND_PORT/docs"
    echo "  Frontend: http://localhost:$FRONTEND_PORT"
    
    # Show mobile access info if services are running
    if check_port $BACKEND_PORT && check_port $FRONTEND_PORT; then
        local local_ip=$(get_local_ip)
        if [ -n "$local_ip" ] && [[ $local_ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
            echo
            print_status "Mobile Access (same WiFi network):"
            echo "  📱 Web App: http://$local_ip:$FRONTEND_PORT"
            echo "  📱 API: http://$local_ip:$BACKEND_PORT"
            echo "  📱 API Docs: http://$local_ip:$BACKEND_PORT/docs"
            echo
            print_warning "For mobile setup, run: ./mobile-setup.sh"
        fi
    fi
    
    echo "  Logs: ./$LOG_DIR/"
}

# Function to show logs
show_logs() {
    local service=${1:-"both"}
    
    case $service in
        "backend")
            print_status "Showing backend logs (Ctrl+C to exit):"
            tail -f "$LOG_DIR/backend.log"
            ;;
        "frontend")
            print_status "Showing frontend logs (Ctrl+C to exit):"
            tail -f "$LOG_DIR/frontend.log"
            ;;
        "both"|*)
            print_status "Showing all logs (Ctrl+C to exit):"
            tail -f "$LOG_DIR/backend.log" "$LOG_DIR/frontend.log"
            ;;
    esac
}

# Function to restart services
restart_services() {
    print_status "Restarting PlayMore Collector services..."
    stop_services
    sleep 2
    start_services
}

# Function to start all services
start_services() {
    print_status "Starting PlayMore Collector..."
    
    # Cleanup first
    cleanup_ports
    
    # Start backend
    if start_backend; then
        # Start frontend
        if start_frontend; then
            print_success "PlayMore Collector started successfully!"
            echo
            show_status
        else
            print_error "Failed to start frontend"
            stop_services
            exit 1
        fi
    else
        print_error "Failed to start backend"
        exit 1
    fi
}

# Function to setup environment
setup_environment() {
    print_status "Setting up PlayMore Collector environment..."
    
    # Create necessary directories
    mkdir -p "$LOG_DIR"
    mkdir -p "$BACKEND_DIR/uploads"
    
    # Copy environment files if they don't exist
    if [ ! -f "$BACKEND_DIR/.env" ]; then
        if [ -f "$BACKEND_DIR/env.example" ]; then
            cp "$BACKEND_DIR/env.example" "$BACKEND_DIR/.env"
            print_warning "Backend .env file created from example. Please configure your API keys."
        fi
    fi
    
    if [ ! -f "$FRONTEND_DIR/.env" ]; then
        if [ -f "$FRONTEND_DIR/env.example" ]; then
            cp "$FRONTEND_DIR/env.example" "$FRONTEND_DIR/.env"
            print_status "Frontend .env file created from example."
        fi
    fi
    
    print_success "Environment setup completed"
}

# Signal handlers for graceful shutdown
cleanup_on_exit() {
    print_status "Received shutdown signal, cleaning up..."
    stop_services
    exit 0
}

trap cleanup_on_exit SIGINT SIGTERM

# Main script logic
case "${1:-start}" in
    "start")
        setup_environment
        start_services
        ;;
    "stop")
        stop_services
        ;;
    "restart")
        restart_services
        ;;
    "status")
        show_status
        ;;
    "logs")
        show_logs "${2:-both}"
        ;;
    "cleanup")
        cleanup_ports
        ;;
    "setup")
        setup_environment
        ;;
    *)
        echo "PlayMore Collector Management Script"
        echo
        echo "Usage: $0 [command]"
        echo
        echo "Commands:"
        echo "  start     Start all services (default)"
        echo "  stop      Stop all services"
        echo "  restart   Restart all services"
        echo "  status    Show service status"
        echo "  logs      Show logs [backend|frontend|both]"
        echo "  cleanup   Clean up ports and processes"
        echo "  setup     Setup environment"
        echo
        echo "Examples:"
        echo "  $0 start"
        echo "  $0 logs backend"
        echo "  $0 status"
        exit 1
        ;;
esac
