# PlayMore Collector - Makefile for common operations

.PHONY: help start stop restart status logs monitor setup clean install

# Default target
help:
	@echo "PlayMore Collector - Available Commands:"
	@echo ""
	@echo "  make start     - Start all services"
	@echo "  make stop      - Stop all services"
	@echo "  make restart   - Restart all services"
	@echo "  make status    - Show service status"
	@echo "  make logs      - Show logs for all services"
	@echo "  make monitor   - Monitor services continuously"
	@echo "  make setup     - Setup environment"
	@echo "  make clean     - Clean up temporary files"
	@echo "  make install   - Install dependencies for both services"
	@echo ""

# Start services
start:
	@./start.sh start

# Stop services
stop:
	@./stop.sh all

# Restart services
restart:
	@./start.sh restart

# Show status
status:
	@./start.sh status

# Show logs
logs:
	@./start.sh logs both

# Monitor services
monitor:
	@./monitor.sh monitor

# Setup environment
setup:
	@./setup.sh

# Clean up
clean:
	@echo "Cleaning up temporary files..."
	@rm -f .backend.pid .frontend.pid
	@rm -rf __pycache__ */__pycache__ */*/__pycache__
	@rm -f *.pyc */*.pyc */*/*.pyc
	@rm -rf logs/*.log
	@echo "Cleanup completed"

# Install dependencies
install:
	@echo "Installing backend dependencies..."
	@cd backend && python3 -m venv venv && source venv/bin/activate && pip install -r requirements.txt
	@echo "Installing frontend dependencies..."
	@cd frontend && npm install
	@echo "Dependencies installed successfully"
