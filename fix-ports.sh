#!/bin/bash

# Quick port cleanup script for immediate use

echo "🔧 Quick Port Cleanup for PlayMore Collector"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Function to kill all processes on a port
kill_port_processes() {
    local port=$1
    local service_name=$2
    
    print_status "Checking port $port for $service_name..."
    
    local pids=$(lsof -ti:$port 2>/dev/null || echo "")
    
    if [ -n "$pids" ]; then
        print_warning "Found processes on port $port: $pids"
        
        # Try graceful shutdown first
        for pid in $pids; do
            print_status "Attempting graceful shutdown of PID $pid..."
            kill -TERM "$pid" 2>/dev/null || true
        done
        
        # Wait a moment
        sleep 3
        
        # Check if still running and force kill
        local remaining_pids=$(lsof -ti:$port 2>/dev/null || echo "")
        if [ -n "$remaining_pids" ]; then
            print_warning "Force killing remaining processes: $remaining_pids"
            for pid in $remaining_pids; do
                kill -9 "$pid" 2>/dev/null || true
            done
        fi
        
        # Final check
        sleep 1
        local final_pids=$(lsof -ti:$port 2>/dev/null || echo "")
        if [ -n "$final_pids" ]; then
            print_error "Failed to kill all processes on port $port"
            return 1
        else
            print_success "Successfully cleared port $port"
            return 0
        fi
    else
        print_success "Port $port is already free"
        return 0
    fi
}

# Clean up both ports
print_status "Starting port cleanup..."

backend_success=false
frontend_success=false

if kill_port_processes 8000 "Backend"; then
    backend_success=true
fi

if kill_port_processes 3000 "Frontend"; then
    frontend_success=true
fi

echo
echo "=========================================="
print_status "Cleanup Summary:"
echo "=========================================="

if $backend_success; then
    print_success "Backend port 8000: CLEARED"
else
    print_error "Backend port 8000: FAILED"
fi

if $frontend_success; then
    print_success "Frontend port 3000: CLEARED"
else
    print_error "Frontend port 3000: FAILED"
fi

echo "=========================================="

if $backend_success && $frontend_success; then
    print_success "All ports cleared successfully!"
    echo
    print_status "You can now run: ./start.sh"
else
    print_error "Some ports could not be cleared."
    print_status "Try running this script again or manually check the processes."
fi
