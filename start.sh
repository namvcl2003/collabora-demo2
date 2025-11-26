#!/bin/bash

echo "🚀 Starting Collabora Demo (Simplified Approach)"
echo ""
echo "Using host.docker.internal (like Google AI tutorial)"
echo ""

# Clean up
echo "1️⃣  Cleaning up..."
docker rm -f collabora-online 2>/dev/null
pkill -f "uvicorn" 2>/dev/null
pkill -f "npm" 2>/dev/null
sleep 2

# Start Collabora
echo ""
echo "2️⃣  Starting Collabora..."
docker-compose up -d

echo "⏳ Waiting for Collabora (40 seconds)..."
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
    echo "❌ Collabora failed to start"
    exit 1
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
curl -s http://localhost:8000/health | python3 -m json.tool 2>/dev/null || true

# Test from Docker
echo ""
echo "6️⃣  Testing WOPI from container..."
docker exec collabora-online curl -s http://host.docker.internal:8000/health > /dev/null && echo "✅ WOPI accessible from container"

# Start Frontend
echo ""
echo "7️⃣  Starting Frontend..."
cd frontend
npm run dev > ../frontend.log 2>&1 &
cd ..

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Started!"
echo ""
echo "🌐 Access: http://localhost:3000"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
