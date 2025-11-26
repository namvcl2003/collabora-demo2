#!/bin/bash

echo "🔄 Restarting Collabora Demo with new configuration..."

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Stop all services
echo -e "${YELLOW}⏹️  Stopping all services...${NC}"
docker-compose down
pkill -f "uvicorn main:app"
pkill -f "npm run dev"

sleep 2

# Get host IP
HOST_IP=$(ipconfig getifaddr en0 2>/dev/null || hostname -I | awk '{print $1}' || echo "localhost")
echo -e "${GREEN}🌐 Host IP: $HOST_IP${NC}"

# Restart Collabora with new config
echo -e "${YELLOW}🐳 Starting Collabora...${NC}"
docker-compose up -d

echo -e "${YELLOW}⏳ Waiting for Collabora to start (30 seconds)...${NC}"
sleep 30

# Start Backend
echo -e "${YELLOW}🐍 Starting Backend...${NC}"
cd backend

if [ ! -d "venv" ]; then
    python3 -m venv venv
fi

source venv/bin/activate
pip install -q -r requirements.txt

echo -e "${GREEN}✅ Backend starting on http://0.0.0.0:8000${NC}"
uvicorn main:app --reload --host 0.0.0.0 --port 8000 > backend.log 2>&1 &
BACKEND_PID=$!

cd ..

# Wait for backend to start
sleep 3

# Start Frontend
echo -e "${YELLOW}⚛️  Starting Frontend...${NC}"
cd frontend

if [ ! -d "node_modules" ]; then
    npm install
fi

# Create .env file with host IP
echo "VITE_API_URL=http://$HOST_IP:8000" > .env

echo -e "${GREEN}✅ Frontend starting on http://localhost:3000${NC}"
npm run dev > frontend.log 2>&1 &
FRONTEND_PID=$!

cd ..

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}🎉 All services started!${NC}"
echo ""
echo -e "📍 Frontend:   ${GREEN}http://localhost:3000${NC}"
echo -e "📍 Backend:    ${GREEN}http://$HOST_IP:8000${NC}"
echo -e "📍 Collabora:  ${GREEN}http://localhost:9980${NC}"
echo ""
echo -e "${YELLOW}📝 Logs:${NC}"
echo -e "   Backend:  tail -f backend/backend.log"
echo -e "   Frontend: tail -f frontend/frontend.log"
echo ""
echo -e "${YELLOW}⚠️  Important: Access frontend via http://localhost:3000${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Save PIDs
echo "$BACKEND_PID" > .backend.pid
echo "$FRONTEND_PID" > .frontend.pid

echo ""
echo -e "${YELLOW}To stop all services: ./stop.sh${NC}"
