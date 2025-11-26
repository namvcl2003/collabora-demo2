# 🚨 WebSocket Connection Failed - Final Solution

## Vấn đề hiện tại

```
WebSocket connection to 'wss://localhost:9980/cool/...' failed
```

**Root causes:**
1. ❌ WebSocket đang dùng **WSS** (secure) nhưng Collabora chạy **HTTP**
2. ❌ URL encoding quá mức (encode cả `:` và `/`)
3. ❌ Collabora không nhận diện được reverse proxy

## ⚡ Solution 1: Fix và restart (Recommended)

```bash
./fix-websocket.sh
```

Script này sẽ:
- ✅ Update docker-compose với config mới
- ✅ Fix URL encoding trong backend
- ✅ Restart tất cả services
- ✅ Test connections

Sau đó truy cập: **http://localhost:3000**

---

## 🔧 Solution 2: Manual fix

### Bước 1: Stop tất cả

```bash
docker-compose down
pkill -f uvicorn
pkill -f npm
```

### Bước 2: Sửa docker-compose.yml

File đã được update với:
```yaml
environment:
  - extra_params=--o:ssl.enable=false --o:ssl.termination=true --o:net.frame_ancestors=* --o:net.proto=IPv4
  - aliasgroup1=http://localhost:3000
```

### Bước 3: Restart Collabora

```bash
docker-compose up -d
```

Đợi 30 giây.

### Bước 4: Restart Backend

Backend đã được fix URL encoding (`safe=':/'` thay vì `safe=''`)

```bash
cd backend
source venv/bin/activate
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Bước 5: Restart Frontend

```bash
cd frontend
npm run dev
```

### Bước 6: Test

Truy cập: **http://localhost:3000** (PHẢI dùng localhost)

---

## 🎯 Solution 3: Dùng Collabora stable version

Nếu vẫn không work, thử version cũ hơn:

```bash
# Stop current
docker-compose down

# Use stable version
docker-compose -f docker-compose-stable.yml up -d
```

Stable version: `23.05.5.1.1` (tested and working)

---

## 🧪 Verify WebSocket

### Test 1: Check protocol

Mở browser DevTools (F12) → Network tab → WS filter

Upload file, phải thấy:
```
ws://localhost:9980/cool/...  ← WS, not WSS!
Status: 101 Switching Protocols
```

### Test 2: Check backend logs

```bash
tail -f backend.log
```

Phải thấy:
```
🔗 Collabora URL: http://localhost:9980/browser/dist/cool.html?WOPISrc=...
🔗 WOPI Source: http://172.20.10.3:8000/wopi/files/...
🔗 Encoded WOPI: http://172.20.10.3:8000/wopi/files/...  ← No %3A%2F%2F!
```

### Test 3: Check Collabora logs

```bash
docker logs -f collabora-online
```

Tìm:
- "WOPI" requests
- "CheckFileInfo" 
- "GetFile"

Không được thấy errors về SSL hoặc WebSocket.

---

## 🔍 Debug deep dive

### Check Collabora config

```bash
docker exec -it collabora-online cat /etc/coolwsd/coolwsd.xml | grep -A 5 "ssl\|frame_ancestors"
```

Phải thấy:
```xml
<ssl enable="false">
<net>
  <frame_ancestors>*</frame_ancestors>
</net>
```

### Check WebSocket endpoint

```bash
# Test WebSocket endpoint từ host
wscat -c ws://localhost:9980/cool/ws
```

Nếu wscat không có:
```bash
npm install -g wscat
```

### Manual test WOPI

```bash
# Get file_id and token from browser console or backend logs
FILE_ID="your-file-id"
TOKEN="your-token"

# Test CheckFileInfo
curl "http://172.20.10.3:8000/wopi/files/$FILE_ID?access_token=$TOKEN"

# Should return JSON with file info
```

---

## 📊 Expected flow

Khi work đúng:

```
1. Browser loads: http://localhost:3000
2. Upload file → Backend
3. Backend returns: collabora_url
4. Frontend loads iframe: http://localhost:9980/browser/dist/cool.html?WOPISrc=...
5. Collabora JS loads
6. WebSocket connects: ws://localhost:9980/cool/... ← WS not WSS!
7. Collabora calls backend:
   - GET http://172.20.10.3:8000/wopi/files/{id}
   - GET http://172.20.10.3:8000/wopi/files/{id}/contents
8. Document loads ✅
9. Edit and save:
   - POST http://172.20.10.3:8000/wopi/files/{id}/contents
```

---

## 🚨 Common mistakes

### ❌ Mistake 1: Truy cập qua HTTPS

Collabora không có SSL. Phải dùng **HTTP**.

### ❌ Mistake 2: Truy cập qua IP thay vì localhost

Phải dùng: `http://localhost:3000`
Không dùng: `http://172.20.10.3:3000`

### ❌ Mistake 3: Backend không accessible từ container

Test:
```bash
docker exec -it collabora-online curl http://host.docker.internal:8000/health
```

Phải return JSON.

### ❌ Mistake 4: CSP blocking

Check browser console, không được thấy CSP errors.

---

## ✅ Success checklist

- [ ] Truy cập http://localhost:3000 (không phải IP)
- [ ] Backend logs hiển thị WOPI URL không bị encode quá mức
- [ ] Browser Network tab: WS connection (không phải WSS)
- [ ] WS status: 101 Switching Protocols
- [ ] Document editor loads
- [ ] Có thể gõ text vào document
- [ ] Không có error popups
- [ ] Backend logs: GET /wopi/files/... khi save

---

## 🆘 Vẫn không work?

### Last resort: Fresh start

```bash
# Remove everything
docker-compose down -v
docker rm -f collabora-online
rm -rf backend/__pycache__
rm -rf frontend/node_modules/.vite

# Use stable version
docker-compose -f docker-compose-stable.yml up -d

# Wait 60 seconds (important!)
sleep 60

# Start backend & frontend
./fix-websocket.sh
```

### Share debug info

Nếu vẫn lỗi, share:

1. **Backend logs** (first 20 lines after upload):
```bash
tail -20 backend.log
```

2. **Collabora logs** (last 50 lines):
```bash
docker logs collabora-online | tail -50
```

3. **Browser console** (screenshot of errors)

4. **Browser Network tab** → WS filter (screenshot)

5. **Output of**:
```bash
curl http://localhost:8000/health | python3 -m json.tool
docker exec -it collabora-online curl http://host.docker.internal:8000/health
```

---

## 💡 Pro tips

### Tip 1: Clear browser cache

```
Cmd+Shift+R (Mac) hoặc Ctrl+Shift+R (Windows)
```

### Tip 2: Disable browser extensions

Một số extensions block WebSocket. Test trong Incognito mode.

### Tip 3: Check firewall

Đảm bảo ports 3000, 8000, 9980 không bị block.

```bash
# macOS
sudo lsof -i :9980

# Linux
sudo netstat -tulpn | grep 9980
```

### Tip 4: Monitor real-time

Terminal 1:
```bash
docker logs -f collabora-online
```

Terminal 2:
```bash
tail -f backend.log
```

Terminal 3:
```bash
tail -f frontend.log
```

Upload file và xem logs real-time.

---

**TL;DR:**

1. Run `./fix-websocket.sh`
2. Wait 30s
3. Access `http://localhost:3000`
4. If still fails, use `docker-compose-stable.yml`

🚀 Good luck!
