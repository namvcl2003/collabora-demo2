# 🔧 Fix WebSocket Error

## Vấn đề

Collabora hiển thị lỗi:
```
Failed to establish socket connection or socket connection closed unexpectedly.
The reverse proxy might be misconfigured.
```

## Nguyên nhân

1. **URL không đúng**: Collabora URL format thay đổi theo version
2. **WOPI Base URL không accessible**: Collabora không thể gọi backend
3. **WebSocket bị block**: Proxy không forward WebSocket

## ⚡ Quick Fix

### Bước 1: Test Collabora endpoints

```bash
./test-collabora.sh
```

Xem endpoint nào trả về HTML/200 OK.

### Bước 2: Check backend logs

```bash
# Xem backend console, tìm dòng:
🔗 Collabora URL: http://localhost:9980/browser/...
🔗 WOPI Source: http://YOUR_IP:8000/wopi/files/...
```

**Quan trọng**: `WOPI Source` phải là IP thực (không phải localhost)!

### Bước 3: Test WOPI từ container

```bash
# Vào container Collabora
docker exec -it collabora-online bash

# Test từ trong container
curl http://host.docker.internal:8000/health
# HOẶC
curl http://YOUR_IP:8000/health
```

Phải thấy response JSON. Nếu không, Collabora không thể gọi backend.

### Bước 4: Restart với config đúng

```bash
./stop.sh
./restart.sh
```

## 🔍 Debug chi tiết

### Test 1: Xác định Collabora URL format

```bash
# Test các URL format khác nhau
curl -I http://localhost:9980/browser/dist/cool.html
curl -I http://localhost:9980/loleaflet/dist/loleaflet.html
curl -I http://localhost:9980/cool/cool.html
```

Cái nào trả về `200 OK` hoặc `302` thì dùng cái đó.

### Test 2: Verify WOPI endpoints

```bash
# Lấy file_id và access_token từ backend logs
# Test CheckFileInfo
curl "http://YOUR_IP:8000/wopi/files/FILE_ID?access_token=TOKEN"

# Test GetFile
curl "http://YOUR_IP:8000/wopi/files/FILE_ID/contents?access_token=TOKEN"
```

### Test 3: Check WebSocket

Mở browser DevTools → Network → WS tab

Phải thấy WebSocket connection với status "101 Switching Protocols"

## 🛠️ Solutions

### Solution 1: Sửa Collabora URL trong backend

Sửa file `backend/main.py`, dòng ~310:

```python
# Thử format khác
collabora_url = f"{COLLABORA_URL}/loleaflet/dist/loleaflet.html?WOPISrc={encoded_wopi_src}&access_token={access_token}"

# Hoặc
collabora_url = f"{COLLABORA_URL}/cool/cool.html?WOPISrc={encoded_wopi_src}&access_token={access_token}"
```

### Solution 2: Fix WOPI Base URL

Đảm bảo backend print ra đúng IP:

```bash
cd backend
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Xem console:
```
🌐 WOPI Base URL: http://192.168.1.100:8000  ← Phải là IP, không phải localhost
🌐 Host IP: 192.168.1.100
```

### Solution 3: Fix Docker network

Sửa `docker-compose.yml`:

```yaml
extra_hosts:
  - "host.docker.internal:host-gateway"

# Hoặc dùng network_mode: host (chỉ Linux)
network_mode: "host"
```

### Solution 4: Dùng Nginx reverse proxy (Recommended)

Tạo file `nginx.conf`:

```nginx
upstream backend {
    server host.docker.internal:8000;
}

upstream collabora {
    server localhost:9980;
}

server {
    listen 8080;

    location /collabora/ {
        proxy_pass http://collabora/;
        proxy_set_header Host $host;
        
        # WebSocket support
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 86400;
    }

    location /wopi/ {
        proxy_pass http://backend/wopi/;
        proxy_set_header Host $host;
    }

    location / {
        proxy_pass http://localhost:3000/;
    }
}
```

Start Nginx:
```bash
docker run -d \
  --name nginx-proxy \
  -p 8080:8080 \
  -v $(pwd)/nginx.conf:/etc/nginx/conf.d/default.conf \
  nginx:alpine
```

Truy cập: `http://localhost:8080`

## 📊 Check logs

### Backend logs

```bash
tail -f backend/backend.log
```

Tìm:
- `📨 GET /wopi/files/{id}` - Collabora gọi CheckFileInfo
- `📨 GET /wopi/files/{id}/contents` - Collabora lấy file
- `📨 POST /wopi/files/{id}/contents` - Lưu thay đổi

### Collabora logs

```bash
docker logs -f collabora-online
```

Tìm lỗi liên quan đến WOPI hoặc WebSocket.

### Frontend console

F12 → Console tab

Tìm:
- CORS errors
- WebSocket errors
- Network errors

## ✅ Success indicators

Khi setup đúng, bạn sẽ thấy:

1. **Backend logs**:
```
📨 GET /wopi/files/xxx
📨 GET /wopi/files/xxx/contents
[Sau khi edit]
📨 POST /wopi/files/xxx/contents
```

2. **Browser Network tab**:
```
GET /browser/dist/cool.html - 200 OK
WS wss://... - 101 Switching Protocols
GET /wopi/files/xxx - 200 OK
```

3. **Collabora UI**: Document loads và editable

## 🚨 Nếu vẫn không work

### Option A: Dùng version cũ của Collabora

```yaml
# docker-compose.yml
services:
  collabora:
    image: collabora/code:23.05.5.1.1  # Stable version
```

### Option B: Test với file đơn giản

Tạo file .txt thay vì .docx để test:

```bash
echo "Hello World" > test.txt
# Upload test.txt
```

### Option C: Disable WebSocket (fallback mode)

Thêm vào Collabora config:

```yaml
environment:
  - extra_params=--o:ssl.enable=false --o:net.proto=IPv4 --o:websocket=false
```

---

**Need more help?** Share:
1. Output of `./test-collabora.sh`
2. Backend console logs (đặc biệt dòng "🔗 Collabora URL")
3. Browser console errors
4. `docker logs collabora-online | tail -50`
