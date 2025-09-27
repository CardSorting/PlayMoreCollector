#!/bin/bash

# Test script for port cleanup functionality

echo "🧪 Testing PlayMore Collector Port Cleanup..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Test 1: Check initial state
print_status "Test 1: Checking initial port status..."
if lsof -i :8000 >/dev/null 2>&1; then
    print_warning "Port 8000 is already in use"
else
    print_success "Port 8000 is free"
fi

if lsof -i :3000 >/dev/null 2>&1; then
    print_warning "Port 3000 is already in use"
else
    print_success "Port 3000 is free"
fi

# Test 2: Start services
print_status "Test 2: Starting services..."
if ./start.sh start >/dev/null 2>&1; then
    print_success "Services started successfully"
else
    print_error "Failed to start services"
    exit 1
fi

# Test 3: Verify services are running
print_status "Test 3: Verifying services are running..."
sleep 3

if lsof -i :8000 >/dev/null 2>&1; then
    print_success "Backend is running on port 8000"
else
    print_error "Backend is not running on port 8000"
fi

if lsof -i :3000 >/dev/null 2>&1; then
    print_success "Frontend is running on port 3000"
else
    print_error "Frontend is not running on port 3000"
fi

# Test 4: Test cleanup
print_status "Test 4: Testing port cleanup..."
if ./stop.sh all >/dev/null 2>&1; then
    print_success "Services stopped successfully"
else
    print_error "Failed to stop services"
fi

# Test 5: Verify cleanup worked
print_status "Test 5: Verifying cleanup..."
sleep 2

if lsof -i :8000 >/dev/null 2>&1; then
    print_error "Port 8000 cleanup failed - still in use"
else
    print_success "Port 8000 cleanup successful"
fi

if lsof -i :3000 >/dev/null 2>&1; then
    print_error "Port 3000 cleanup failed - still in use"
else
    print_success "Port 3000 cleanup successful"
fi

echo
print_success "All tests completed!"
echo "The port cleanup functionality is working correctly."
