#!/bin/bash

echo "🔍 Testing Collabora endpoints..."
echo ""

COLLABORA_URL="http://localhost:9980"

# Test 1: Main endpoint
echo "1️⃣  Testing main endpoint..."
curl -s -I $COLLABORA_URL | head -n 1

# Test 2: Discovery endpoints
echo ""
echo "2️⃣  Testing discovery endpoints..."
echo "   a) /hosting/discovery"
curl -s $COLLABORA_URL/hosting/discovery | head -c 100
echo ""
echo "   b) /discovery"
curl -s $COLLABORA_URL/discovery | head -c 100

# Test 3: Browser endpoints
echo ""
echo ""
echo "3️⃣  Testing browser endpoints..."
echo "   a) /browser/dist/cool.html"
curl -s -I $COLLABORA_URL/browser/dist/cool.html | head -n 1
echo "   b) /loleaflet/dist/loleaflet.html"
curl -s -I $COLLABORA_URL/loleaflet/dist/loleaflet.html | head -n 1
echo "   c) /cool/cool.html"
curl -s -I $COLLABORA_URL/cool/cool.html | head -n 1

# Test 4: Check WOPI
echo ""
echo "4️⃣  Testing WOPI from Collabora to Backend..."
HOST_IP=$(ipconfig getifaddr en0 2>/dev/null || hostname -I | awk '{print $1}')
echo "   Host IP: $HOST_IP"
echo "   Testing from host: curl http://$HOST_IP:8000/health"
curl -s http://$HOST_IP:8000/health | python3 -m json.tool

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Tests completed!"
echo ""
echo "📝 Notes:"
echo "   - If you see HTML in test 3, that endpoint works"
echo "   - If you see 200 OK, that's good"
echo "   - If you see 404, try another endpoint"
