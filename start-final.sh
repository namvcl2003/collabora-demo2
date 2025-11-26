#!/bin/bash

echo "🔧 Final Fix: Remove SSL termination (no reverse proxy needed)"
echo ""

# Stop everything
echo "1️⃣  Cleaning up old containers..."
docker rm -f collabora-online 2>/dev/null || true
docker-compose down 2>/dev/null || true
pkill -f "uvicorn" 2>/dev/null || true
pkill -f "npm run dev" 2>/dev/null || true

sleep 2

# Start with correct config
echo ""
echo "2️⃣  Starting Collabora (without SSL termination)..."
docker-compose up -d

echo ""
echo "⏳ Waiting for Collabora to fully start (40 seconds)..."
for i in {1..40}; do
    printf "."
    sleep 1
done
echo ""

# Verify Collabora
echo ""
echo "3️⃣  Verifying Collabora..."
if curl -s http://localhost:9980 | grep -q "OK"; then
    echo "✅ Collabora is running"
else
    echo "❌ Collabora check failed"
    echo "Checking logs..."
    docker logs collabora-online | tail -20
fi

# Start Backend
echo ""
echo "4️⃣  Starting Backend..."
cd backend

if [ ! -d "venv" ]; then
    python3 -m venv venv
fi

source venv/bin/activate
pip install -q -r requirements.txt

uvicorn main:app --reload --host 0.0.0.0 --port 8000 > ../backend.log 2>&1 &
BACKEND_PID=$!

cd ..
sleep 3

# Verify Backend
echo ""
echo "5️⃣  Verifying Backend..."
if curl -s http://localhost:8000/health > /dev/null; then
    echo "✅ Backend is running"
    curl -s http://localhost:8000/health | python3 -m json.tool 2>/dev/null || cat
else
    echo "❌ Backend is not running"
fi

# Start Frontend
echo ""
echo "6️⃣  Starting Frontend..."
cd frontend

if [ ! -d "node_modules" ]; then
    echo "Installing npm packages (first time)..."
    npm install
fi

npm run dev > ../frontend.log 2>&1 &
FRONTEND_PID=$!

cd ..

# Save PIDs
echo "$BACKEND_PID" > .backend.pid
echo "$FRONTEND_PID" > .frontend.pid

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ All services started!"
echo ""
echo "🌐 Access: http://localhost:3000"
echo ""
echo "📊 Status:"
echo "   Collabora: http://localhost:9980"
echo "   Backend:   http://localhost:8000"
echo "   Frontend:  http://localhost:3000"
echo ""
echo "📝 Logs:"
echo "   tail -f backend.log"
echo "   tail -f frontend.log"
echo "   docker logs -f collabora-online"
echo ""
echo "⚠️  IMPORTANT:"
echo "   - Access via http://localhost:3000 (NOT IP address)"
echo "   - Wait 10 seconds for frontend to fully start"
echo "   - First load may be slow"
echo ""
echo "🛑 Stop all: ./stop.sh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
