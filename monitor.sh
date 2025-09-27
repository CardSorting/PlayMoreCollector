#!/bin/bash

# PlayMore Collector - Process Monitor Script
# This script monitors the health of backend and frontend services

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
BACKEND_URL="http://localhost:$BACKEND_PORT/health"
FRONTEND_URL="http://localhost:$FRONTEND_PORT"
MONITOR_INTERVAL=5
LOG_FILE="logs/monitor.log"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

print_error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

# Function to log to file
log_to_file() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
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

# Function to check HTTP endpoint
check_http_endpoint() {
    local url=$1
    local timeout=${2:-5}
    
    if curl -s --max-time $timeout "$url" >/dev/null 2>&1; then
        return 0  # Endpoint is responding
    else
        return 1  # Endpoint is not responding
    fi
}

# Function to get service status
get_service_status() {
    local service=$1
    local port=$2
    local url=$3
    
    if check_port $port; then
        if [ -n "$url" ] && check_http_endpoint "$url"; then
            echo "healthy"
        else
            echo "running"
        fi
    else
        echo "stopped"
    fi
}

# Function to check backend health
check_backend_health() {
    local status=$(get_service_status "backend" $BACKEND_PORT $BACKEND_URL)
    local pid=$(lsof -ti:$BACKEND_PORT 2>/dev/null || echo "N/A")
    
    case $status in
        "healthy")
            print_success "Backend: Healthy (PID: $pid, Port: $BACKEND_PORT)"
            log_to_file "Backend: Healthy"
            return 0
            ;;
        "running")
            print_warning "Backend: Running but not responding to health checks (PID: $pid, Port: $BACKEND_PORT)"
            log_to_file "Backend: Running but unhealthy"
            return 1
            ;;
        "stopped")
            print_error "Backend: Stopped"
            log_to_file "Backend: Stopped"
            return 2
            ;;
    esac
}

# Function to check frontend health
check_frontend_health() {
    local status=$(get_service_status "frontend" $FRONTEND_PORT $FRONTEND_URL)
    local pid=$(lsof -ti:$FRONTEND_PORT 2>/dev/null || echo "N/A")
    
    case $status in
        "healthy"|"running")
            print_success "Frontend: Running (PID: $pid, Port: $FRONTEND_PORT)"
            log_to_file "Frontend: Running"
            return 0
            ;;
        "stopped")
            print_error "Frontend: Stopped"
            log_to_file "Frontend: Stopped"
            return 2
            ;;
    esac
}

# Function to show detailed status
show_detailed_status() {
    echo "=========================================="
    print_status "PlayMore Collector Service Status"
    echo "=========================================="
    echo
    
    # Backend status
    local backend_status=$(get_service_status "backend" $BACKEND_PORT $BACKEND_URL)
    local backend_pid=$(lsof -ti:$BACKEND_PORT 2>/dev/null || echo "N/A")
    
    echo "Backend Service:"
    echo "  Status: $backend_status"
    echo "  PID: $backend_pid"
    echo "  Port: $BACKEND_PORT"
    echo "  URL: $BACKEND_URL"
    echo "  API Docs: http://localhost:$BACKEND_PORT/docs"
    echo
    
    # Frontend status
    local frontend_status=$(get_service_status "frontend" $FRONTEND_PORT $FRONTEND_URL)
    local frontend_pid=$(lsof -ti:$FRONTEND_PORT 2>/dev/null || echo "N/A")
    
    echo "Frontend Service:"
    echo "  Status: $frontend_status"
    echo "  PID: $frontend_pid"
    echo "  Port: $FRONTEND_PORT"
    echo "  URL: $FRONTEND_URL"
    echo
    
    # System resources
    echo "System Resources:"
    echo "  CPU Usage: $(top -l 1 | grep "CPU usage" | awk '{print $3}' | sed 's/%//')"
    echo "  Memory Usage: $(ps -A -o %mem | awk '{s+=$1} END {print s "%"}')"
    echo "  Disk Usage: $(df -h . | awk 'NR==2{print $5}')"
    echo
    
    echo "=========================================="
}

# Function to monitor services continuously
monitor_services() {
    print_status "Starting continuous monitoring (Press Ctrl+C to stop)..."
    print_status "Monitoring interval: ${MONITOR_INTERVAL} seconds"
    echo
    
    local backend_failures=0
    local frontend_failures=0
    local max_failures=3
    
    while true; do
        local backend_healthy=false
        local frontend_healthy=false
        
        # Check backend
        if check_backend_health; then
            backend_healthy=true
            backend_failures=0
        else
            backend_failures=$((backend_failures + 1))
            if [ $backend_failures -ge $max_failures ]; then
                print_error "Backend has failed $max_failures consecutive health checks"
                log_to_file "Backend: Multiple health check failures"
            fi
        fi
        
        # Check frontend
        if check_frontend_health; then
            frontend_healthy=true
            frontend_failures=0
        else
            frontend_failures=$((frontend_failures + 1))
            if [ $frontend_failures -ge $max_failures ]; then
                print_error "Frontend has failed $max_failures consecutive health checks"
                log_to_file "Frontend: Multiple health check failures"
            fi
        fi
        
        # Summary
        if $backend_healthy && $frontend_healthy; then
            print_success "All services healthy"
        else
            print_warning "Some services are not healthy"
        fi
        
        echo "---"
        
        sleep $MONITOR_INTERVAL
    done
}

# Function to show logs
show_recent_logs() {
    local lines=${1:-20}
    
    if [ -f "$LOG_FILE" ]; then
        print_status "Recent monitor logs (last $lines lines):"
        echo
        tail -n $lines "$LOG_FILE"
    else
        print_warning "No monitor logs found"
    fi
}

# Create logs directory if it doesn't exist
mkdir -p logs

# Main script logic
case "${1:-status}" in
    "status")
        show_detailed_status
        ;;
    "monitor")
        monitor_services
        ;;
    "backend")
        check_backend_health
        ;;
    "frontend")
        check_frontend_health
        ;;
    "logs")
        show_recent_logs "${2:-20}"
        ;;
    *)
        echo "PlayMore Collector Monitor Script"
        echo
        echo "Usage: $0 [command] [options]"
        echo
        echo "Commands:"
        echo "  status      Show detailed service status (default)"
        echo "  monitor     Monitor services continuously"
        echo "  backend     Check backend health only"
        echo "  frontend    Check frontend health only"
        echo "  logs [n]    Show recent monitor logs (default: 20 lines)"
        echo
        echo "Examples:"
        echo "  $0 status"
        echo "  $0 monitor"
        echo "  $0 logs 50"
        exit 1
        ;;
esac
