#!/bin/bash

echo "🔧 Fixing WebSocket connection issue..."
echo ""

# Stop everything
echo "1️⃣  Stopping all services..."
docker-compose down
pkill -f "uvicorn"
pkill -f "npm"
sleep 2

# Start Collabora with new config
echo ""
echo "2️⃣  Starting Collabora with WebSocket fix..."
docker-compose up -d

echo "⏳ Waiting for Collabora (30 seconds)..."
for i in {1..30}; do
    echo -n "."
    sleep 1
done
echo ""

# Check Collabora
echo ""
echo "3️⃣  Testing Collabora..."
if curl -s http://localhost:9980 > /dev/null; then
    echo "✅ Collabora is running"
else
    echo "❌ Collabora is not running!"
    exit 1
fi

# Start Backend
echo ""
echo "4️⃣  Starting Backend..."
cd backend
source venv/bin/activate 2>/dev/null || python3 -m venv venv && source venv/bin/activate
pip install -q -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000 > ../backend.log 2>&1 &
BACKEND_PID=$!
echo "Backend PID: $BACKEND_PID"
cd ..

sleep 3

# Test backend
echo ""
echo "5️⃣  Testing Backend..."
if curl -s http://localhost:8000/health > /dev/null; then
    echo "✅ Backend is running"
    curl -s http://localhost:8000/health | python3 -m json.tool
else
    echo "❌ Backend is not running!"
fi

# Start Frontend
echo ""
echo "6️⃣  Starting Frontend..."
cd frontend
npm run dev > ../frontend.log 2>&1 &
FRONTEND_PID=$!
echo "Frontend PID: $FRONTEND_PID"
cd ..

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ All services started!"
echo ""
echo "📍 Access: http://localhost:3000"
echo ""
echo "📝 Logs:"
echo "   Backend:  tail -f backend.log"
echo "   Frontend: tail -f frontend.log"
echo "   Collabora: docker logs -f collabora-online"
echo ""
echo "🧪 Test WebSocket:"
echo "   1. Go to http://localhost:3000"
echo "   2. Upload a file"
echo "   3. Open browser console (F12)"
echo "   4. Look for WebSocket (WS) in Network tab"
echo ""
echo "Expected:"
echo "   - WS connection to ws://localhost:9980/cool/..."
echo "   - Status: 101 Switching Protocols"
echo "   - No 'wss' (should be 'ws')"
echo ""
echo "🛑 Stop: ./stop.sh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Save PIDs
echo "$BACKEND_PID" > .backend.pid
echo "$FRONTEND_PID" > .frontend.pid
