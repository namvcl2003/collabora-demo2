#!/bin/bash

echo "🧪 Testing Collabora Demo Setup..."
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Test 1: Backend Health
echo -n "1️⃣  Testing Backend... "
if curl -s http://localhost:8000/health > /dev/null 2>&1; then
    echo -e "${GREEN}✅ OK${NC}"
    curl -s http://localhost:8000/health | python3 -m json.tool
else
    echo -e "${RED}❌ FAILED${NC}"
    echo "   Backend is not running on http://localhost:8000"
fi
echo ""

# Test 2: CORS Headers
echo -n "2️⃣  Testing CORS... "
CORS_RESPONSE=$(curl -s -H "Origin: http://localhost:3000" \
     -H "Access-Control-Request-Method: POST" \
     -H "Access-Control-Request-Headers: Content-Type" \
     -X OPTIONS \
     http://localhost:8000/upload \
     -i)

if echo "$CORS_RESPONSE" | grep -q "access-control-allow-origin"; then
    echo -e "${GREEN}✅ OK${NC}"
    echo "$CORS_RESPONSE" | grep -i "access-control"
else
    echo -e "${RED}❌ FAILED${NC}"
    echo "   CORS headers not found"
fi
echo ""

# Test 3: Collabora
echo -n "3️⃣  Testing Collabora... "
if curl -s http://localhost:9980 > /dev/null 2>&1; then
    echo -e "${GREEN}✅ OK${NC}"
else
    echo -e "${RED}❌ FAILED${NC}"
    echo "   Collabora is not running on http://localhost:9980"
    echo "   Run: docker-compose up -d"
fi
echo ""

# Test 4: Frontend
echo -n "4️⃣  Testing Frontend... "
if curl -s http://localhost:3000 > /dev/null 2>&1; then
    echo -e "${GREEN}✅ OK${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING${NC}"
    echo "   Frontend is not running on http://localhost:3000"
    echo "   Run: cd frontend && npm run dev"
fi
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Summary:"
echo "   Backend:    http://localhost:8000"
echo "   Frontend:   http://localhost:3000"
echo "   Collabora:  http://localhost:9980"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
