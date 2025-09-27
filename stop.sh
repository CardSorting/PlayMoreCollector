#!/bin/bash

# PlayMore Collector - Graceful Shutdown Script
# This script provides graceful shutdown with cleanup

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
BACKEND_PID_FILE=".backend.pid"
FRONTEND_PID_FILE=".frontend.pid"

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

# Function to kill process by PID with graceful shutdown
kill_process_gracefully() {
    local pid=$1
    local service_name=$2
    local timeout=${3:-10}
    
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        print_status "Stopping $service_name (PID: $pid)..."
        
        # Send SIGTERM for graceful shutdown
        kill -TERM "$pid"
        
        # Wait for graceful shutdown
        local count=0
        while kill -0 "$pid" 2>/dev/null && [ $count -lt $timeout ]; do
            sleep 1
            count=$((count + 1))
            if [ $((count % 3)) -eq 0 ]; then
                print_status "Waiting for $service_name to shutdown gracefully... ($count/$timeout)"
            fi
        done
        
        # Force kill if still running
        if kill -0 "$pid" 2>/dev/null; then
            print_warning "$service_name did not shutdown gracefully, force killing..."
            kill -9 "$pid"
            sleep 1
        fi
        
        print_success "$service_name stopped"
    else
        print_warning "$service_name is not running"
    fi
}

# Function to kill all processes on a specific port
kill_processes_on_port() {
    local port=$1
    local service_name=$2
    
    local pids=$(lsof -ti:$port 2>/dev/null || echo "")
    
    if [ -n "$pids" ]; then
        print_status "Found processes on port $port: $pids"
        
        for pid in $pids; do
            kill_process_gracefully "$pid" "$service_name" 5
        done
        
        # Double-check and force kill any remaining processes
        sleep 2
        local remaining_pids=$(lsof -ti:$port 2>/dev/null || echo "")
        if [ -n "$remaining_pids" ]; then
            print_warning "Force killing remaining processes on port $port: $remaining_pids"
            for pid in $remaining_pids; do
                kill -9 "$pid" 2>/dev/null || true
            done
        fi
    fi
}

# Function to stop specific service
stop_service() {
    local service=$1
    
    case $service in
        "backend")
            print_status "Stopping backend service..."
            
            # Try PID file first
            if [ -f "$BACKEND_PID_FILE" ]; then
                local backend_pid=$(cat "$BACKEND_PID_FILE")
                kill_process_gracefully "$backend_pid" "Backend" 15
                rm -f "$BACKEND_PID_FILE"
            fi
            
            # Kill all processes on backend port
            kill_processes_on_port $BACKEND_PORT "Backend"
            ;;
            
        "frontend")
            print_status "Stopping frontend service..."
            
            # Try PID file first
            if [ -f "$FRONTEND_PID_FILE" ]; then
                local frontend_pid=$(cat "$FRONTEND_PID_FILE")
                kill_process_gracefully "$frontend_pid" "Frontend" 10
                rm -f "$FRONTEND_PID_FILE"
            fi
            
            # Kill all processes on frontend port
            kill_processes_on_port $FRONTEND_PORT "Frontend"
            ;;
            
        "all"|*)
            print_status "Stopping all services..."
            
            # Stop backend
            if [ -f "$BACKEND_PID_FILE" ]; then
                local backend_pid=$(cat "$BACKEND_PID_FILE")
                kill_process_gracefully "$backend_pid" "Backend" 15
                rm -f "$BACKEND_PID_FILE"
            fi
            
            # Stop frontend
            if [ -f "$FRONTEND_PID_FILE" ]; then
                local frontend_pid=$(cat "$FRONTEND_PID_FILE")
                kill_process_gracefully "$frontend_pid" "Frontend" 10
                rm -f "$FRONTEND_PID_FILE"
            fi
            
            # Cleanup any remaining processes on ports
            kill_processes_on_port $BACKEND_PORT "Backend"
            kill_processes_on_port $FRONTEND_PORT "Frontend"
            ;;
    esac
}

# Function to cleanup temporary files
cleanup_temp_files() {
    print_status "Cleaning up temporary files..."
    
    # Remove PID files
    [ -f "$BACKEND_PID_FILE" ] && rm -f "$BACKEND_PID_FILE"
    [ -f "$FRONTEND_PID_FILE" ] && rm -f "$FRONTEND_PID_FILE"
    
    # Clean up any Python cache files
    find . -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
    find . -name "*.pyc" -type f -delete 2>/dev/null || true
    
    # Clean up any Node.js cache files
    find . -name "node_modules/.cache" -type d -exec rm -rf {} + 2>/dev/null || true
    
    print_success "Temporary files cleaned up"
}

# Function to show final status
show_final_status() {
    print_status "Final service status:"
    echo
    
    if check_port $BACKEND_PORT; then
        print_error "Backend: Still running on port $BACKEND_PORT"
    else
        print_success "Backend: Stopped"
    fi
    
    if check_port $FRONTEND_PORT; then
        print_error "Frontend: Still running on port $FRONTEND_PORT"
    else
        print_success "Frontend: Stopped"
    fi
    
    echo
}

# Main script logic
print_status "PlayMore Collector Shutdown Script"
echo

case "${1:-all}" in
    "backend")
        stop_service "backend"
        ;;
    "frontend")
        stop_service "frontend"
        ;;
    "all"|*)
        stop_service "all"
        ;;
esac

# Cleanup
cleanup_temp_files

# Show final status
show_final_status

print_success "Shutdown completed successfully!"
