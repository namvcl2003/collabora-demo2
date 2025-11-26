#!/bin/bash

echo "🔧 Fixing 'Unauthorized WOPI host' error..."
echo ""

# Stop old container
echo "1️⃣  Removing old Collabora container..."
docker rm -f collabora-online

# Start with new config (allow all WOPI hosts)
echo ""
echo "2️⃣  Starting Collabora with WOPI host whitelist..."
docker-compose up -d

echo ""
echo "⏳ Waiting for Collabora (40 seconds)..."
for i in {1..40}; do
    printf "."
    sleep 1
done
echo ""

# Verify
echo ""
echo "3️⃣  Verifying setup..."

# Check Collabora
if curl -s http://localhost:9980 | grep -q "OK"; then
    echo "✅ Collabora is running"
else
    echo "❌ Collabora is not responding"
    exit 1
fi

# Check Backend
if curl -s http://localhost:8000/health > /dev/null 2>&1; then
    echo "✅ Backend is running"
else
    echo "⚠️  Backend is not running. Starting..."
    cd backend
    source venv/bin/activate 2>/dev/null
    uvicorn main:app --reload --host 0.0.0.0 --port 8000 > ../backend.log 2>&1 &
    echo $! > ../.backend.pid
    cd ..
    sleep 3
fi

# Check Frontend
if curl -s http://localhost:3000 > /dev/null 2>&1; then
    echo "✅ Frontend is running"
else
    echo "⚠️  Frontend is not running. Starting..."
    cd frontend
    npm run dev > ../frontend.log 2>&1 &
    echo $! > ../.frontend.pid
    cd ..
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Fix applied!"
echo ""
echo "🔑 Changes:"
echo "   - WOPI host whitelist: .*  (allow all)"
echo "   - This allows backend (172.20.10.3) to access Collabora"
echo ""
echo "🌐 Access: http://localhost:3000"
echo ""
echo "📝 Test:"
echo "   1. Upload a .doc or .docx file"
echo "   2. Document editor should load"
echo "   3. No more 'Unauthorized WOPI host' error"
echo ""
echo "🐛 Debug:"
echo "   docker logs collabora-online | grep -i wopi"
echo "   tail -f backend.log"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
