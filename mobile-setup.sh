#!/bin/bash

# PlayMore Collector - Mobile Access Setup Script
# This script helps configure the app for mobile testing on your local network

set -e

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

# Function to get local IP address
get_local_ip() {
    # Try different methods to get the local IP
    local ip=""
    
    # Method 1: ifconfig (macOS/Linux)
    if command -v ifconfig >/dev/null 2>&1; then
        ip=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
    fi
    
    # Method 2: ip command (Linux)
    if [ -z "$ip" ] && command -v ip >/dev/null 2>&1; then
        ip=$(ip route get 1 | awk '{print $NF;exit}')
    fi
    
    # Method 3: hostname command
    if [ -z "$ip" ]; then
        ip=$(hostname -I | awk '{print $1}' 2>/dev/null)
    fi
    
    # Method 4: Network interface check
    if [ -z "$ip" ]; then
        # Get the default route interface
        local interface=$(route -n get default 2>/dev/null | grep interface | awk '{print $2}' || echo "")
        if [ -n "$interface" ]; then
            ip=$(ifconfig "$interface" 2>/dev/null | grep "inet " | awk '{print $2}')
        fi
    fi
    
    echo "$ip"
}

# Function to check if IP is valid
is_valid_ip() {
    local ip=$1
    if [[ $ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        return 0
    else
        return 1
    fi
}

# Function to create mobile environment file
create_mobile_env() {
    local ip=$1
    
    print_status "Creating mobile environment configuration..."
    
    # Create mobile-specific .env for frontend
    cat > frontend/.env.mobile << EOF
# Mobile access configuration
VITE_API_URL=http://${ip}:8000
VITE_MOBILE_MODE=true
EOF
    
    print_success "Mobile environment file created: frontend/.env.mobile"
}

# Function to show network info
show_network_info() {
    local ip=$1
    
    echo
    echo "=========================================="
    print_status "Network Configuration for Mobile Access"
    echo "=========================================="
    echo
    print_success "Your local IP address: $ip"
    echo
    print_status "Access URLs for your phone:"
    echo "  🌐 Web App: http://${ip}:3000"
    echo "  🔧 API: http://${ip}:8000"
    echo "  📚 API Docs: http://${ip}:8000/docs"
    echo
    print_status "QR Codes (if qrencode is installed):"
    
    # Generate QR codes if qrencode is available
    if command -v qrencode >/dev/null 2>&1; then
        echo "  📱 Web App QR Code:"
        qrencode -t ansiutf8 "http://${ip}:3000" 2>/dev/null || true
        echo
        echo "  📱 API Docs QR Code:"
        qrencode -t ansiutf8 "http://${ip}:8000/docs" 2>/dev/null || true
    else
        print_warning "Install 'qrencode' to generate QR codes: brew install qrencode"
    fi
    
    echo
    print_status "Instructions:"
    echo "  1. Make sure your phone is connected to the same WiFi network"
    echo "  2. Open your phone's browser and go to: http://${ip}:3000"
    echo "  3. The app should load and work on your mobile device"
    echo
    echo "=========================================="
}

# Function to check firewall status
check_firewall() {
    print_status "Checking firewall status..."
    
    # Check if firewall might be blocking connections
    if command -v pfctl >/dev/null 2>&1; then
        local firewall_status=$(sudo pfctl -s info 2>/dev/null | grep "Status" || echo "Status: Disabled")
        print_status "Firewall: $firewall_status"
    fi
    
    print_warning "If you can't access from your phone:"
    echo "  - Check your computer's firewall settings"
    echo "  - Ensure both devices are on the same WiFi network"
    echo "  - Try temporarily disabling firewall for testing"
}

# Function to start services for mobile
start_mobile_services() {
    local ip=$1
    
    print_status "Starting services for mobile access..."
    
    # Create mobile environment
    create_mobile_env "$ip"
    
    # Copy mobile env to regular env
    cp frontend/.env.mobile frontend/.env
    
    # Start services
    print_status "Starting PlayMore Collector services..."
    ./start.sh start
    
    if [ $? -eq 0 ]; then
        print_success "Services started successfully!"
        show_network_info "$ip"
        check_firewall
    else
        print_error "Failed to start services"
        exit 1
    fi
}

# Main script logic
print_status "PlayMore Collector - Mobile Access Setup"
echo

# Get local IP address
print_status "Detecting your local IP address..."
LOCAL_IP=$(get_local_ip)

if [ -z "$LOCAL_IP" ] || ! is_valid_ip "$LOCAL_IP"; then
    print_error "Could not detect your local IP address"
    print_status "Please manually enter your IP address:"
    read -p "Enter your local IP (e.g., 192.168.1.100): " LOCAL_IP
    
    if [ -z "$LOCAL_IP" ] || ! is_valid_ip "$LOCAL_IP"; then
        print_error "Invalid IP address provided"
        exit 1
    fi
fi

print_success "Detected IP address: $LOCAL_IP"

# Check if services are already running
if ./start.sh status >/dev/null 2>&1; then
    print_warning "Services are already running"
    print_status "Updating configuration for mobile access..."
    create_mobile_env "$LOCAL_IP"
    cp frontend/.env.mobile frontend/.env
    show_network_info "$LOCAL_IP"
    check_firewall
else
    # Start services with mobile configuration
    start_mobile_services "$LOCAL_IP"
fi

echo
print_success "Mobile setup completed!"
print_status "Your phone should now be able to access the app at: http://${LOCAL_IP}:3000"
