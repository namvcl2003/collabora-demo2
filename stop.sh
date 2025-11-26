#!/bin/bash

echo "⏹️  Stopping all services..."

# Stop Docker
docker-compose down

# Stop Backend
if [ -f .backend.pid ]; then
    kill $(cat .backend.pid) 2>/dev/null
    rm .backend.pid
fi

# Stop Frontend
if [ -f .frontend.pid ]; then
    kill $(cat .frontend.pid) 2>/dev/null
    rm .frontend.pid
fi

# Fallback: kill by name
pkill -f "uvicorn main:app"
pkill -f "npm run dev"

echo "✅ All services stopped"
