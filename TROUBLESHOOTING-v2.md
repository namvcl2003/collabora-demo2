# 🔧 Hướng dẫn xử lý lỗi

## 🎯 Các vấn đề thường gặp

### 1. Lỗi CORS
**Triệu chứng**: Console hiện "has been blocked by CORS policy"

**Nguyên nhân**: Frontend và Backend chạy trên các origin khác nhau

### 2. Lỗi CSP (Content Security Policy)
**Triệu chứng**: "violates the following Content Security Policy directive: frame-ancestors"

**Nguyên nhân**: Collabora iframe bị chặn bởi CSP policy

### 3. Lỗi "localhost đã từ chối kết nối"
**Triệu chứng**: Collabora không load được, hiện icon file lỗi

**Nguyên nhân**: Collabora (trong Docker) không thể kết nối đến backend

## ⚡ Giải pháp nhanh nhất

### Dùng script restart tự động:

```bash
./stop.sh      # Dừng tất cả services
./restart.sh   # Khởi động lại với config đúng
```

Script này sẽ tự động:
- ✅ Detect IP của máy host
- ✅ Config Collabora cho phép domain của bạn  
- ✅ Start backend với IP đúng để Collabora truy cập được
- ✅ Tạo .env file cho frontend
- ✅ Start tất cả services với config phù hợp

**Sau khi chạy xong**, truy cập: `http://localhost:3000`

## 🔧 Hoặc làm thủ công

### Bước 1: Dừng tất cả

```bash
docker-compose down
pkill -f "uvicorn"
pkill -f "npm"
```

### Bước 2: Lấy IP của máy

```bash
# macOS
ipconfig getifaddr en0

# Linux
hostname -I | awk '{print $1}'
```

Giả sử IP là `192.168.1.100`

### Bước 3: Restart Collabora

```bash
# Sửa docker-compose.yml, thay domain:
# domain=localhost|192\\.168\\.1\\.100

docker-compose up -d
```

Đợi 30 giây.

### Bước 4: Start Backend

```bash
cd backend
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Backend sẽ tự động:
- Detect IP: `192.168.1.100`
- Set WOPI Base URL: `http://192.168.1.100:8000`
- Print ra console để bạn kiểm tra

### Bước 5: Start Frontend

```bash
cd frontend

# Tạo .env với IP thực
echo "VITE_API_URL=http://192.168.1.100:8000" > .env

# Start
npm run dev
```

### Bước 6: Truy cập

**Quan trọng**: Truy cập qua `http://localhost:3000`

KHÔNG truy cập qua `http://192.168.1.100:3000` vì Collabora chỉ whitelist `localhost`

## 📊 Kiểm tra setup

### Test 1: Backend health

```bash
curl http://localhost:8000/health
```

Kết quả mong đợi:
```json
{
  "status": "healthy",
  "collabora_url": "http://localhost:9980",
  "wopi_base_url": "http://192.168.1.100:8000"
}
```

### Test 2: CORS

```bash
curl -H "Origin: http://localhost:3000" \
     -H "Access-Control-Request-Method: POST" \
     -X OPTIONS \
     http://localhost:8000/upload \
     -v
```

Phải thấy:
```
< Access-Control-Allow-Origin: http://localhost:3000
< Access-Control-Allow-Methods: *
```

### Test 3: Collabora

```bash
curl -I http://localhost:9980
```

Phải thấy `HTTP/1.1 200 OK`

### Test script tự động

```bash
./test-setup.sh
```

## 🎯 Hiểu rõ vấn đề

### Kiến trúc network

```
┌─────────────────────────────────────────────┐
│  Browser (http://localhost:3000)            │
│  ┌──────────────────────────────┐           │
│  │  Frontend React              │           │
│  └──────────────────────────────┘           │
│              ↓ API calls                     │
│              ↓ (http://192.168.1.100:8000)  │
└─────────────────────────────────────────────┘
                ↓
┌─────────────────────────────────────────────┐
│  Host Machine (192.168.1.100)               │
│  ┌──────────────────────────────┐           │
│  │  Backend FastAPI :8000       │           │
│  └──────────────────────────────┘           │
│              ↑                               │
│              ↑ WOPI calls                    │
│  ┌──────────────────────────────┐           │
│  │  Docker Container            │           │
│  │  Collabora :9980             │           │
│  └──────────────────────────────┘           │
└─────────────────────────────────────────────┘
```

### Tại sao cần IP thực?

1. **Backend dùng `localhost:8000`**: Browser có thể truy cập ✅

2. **Collabora trong Docker dùng `localhost:8000`**: ❌ Không truy cập được!
   - `localhost` trong container là container itself
   - Cần dùng IP thực của host: `192.168.1.100:8000`

3. **WOPI Base URL phải là IP mà Collabora reach được**:
   ```
   WOPI_BASE_URL = http://192.168.1.100:8000
   ```

### Tại sao phải truy cập qua localhost:3000?

Collabora được config với `domain=localhost`. Nếu truy cập qua IP, Collabora sẽ từ chối.

## 🐛 Debug logs

Backend có logging chi tiết:

```
🌐 WOPI Base URL: http://192.168.1.100:8000
🌐 Host IP: 192.168.1.100
📨 POST /upload
📤 Uploading file: document.docx
📦 File size: 12345 bytes
✅ File uploaded successfully: abc-123
📨 GET /wopi/url
```

## ❌ Lỗi thường gặp

### "Network Error" khi upload

**Nguyên nhân**: Backend không chạy hoặc sai URL

**Giải pháp**:
```bash
curl http://localhost:8000/health
```

### "frame-ancestors" CSP error

**Nguyên nhân**: CSP headers chưa đúng

**Giải pháp**: Đã fix trong code mới, restart lại

### Collabora không load

**Nguyên nhân**: WOPI URL không đúng

**Giải pháp**: 
1. Kiểm tra backend console: "🌐 WOPI Base URL: ..."
2. Đảm bảo là IP thực, không phải localhost
3. Test: `curl http://YOUR_IP:8000/health` từ terminal

### Docker không khởi động

```bash
docker logs collabora-online
```

Xem logs để biết lỗi cụ thể.

## 🚀 Production setup

Trong production, dùng Nginx reverse proxy:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    # Frontend
    location / {
        root /var/www/frontend/dist;
        try_files $uri /index.html;
    }

    # Backend API  
    location /api/ {
        proxy_pass http://localhost:8000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    # Collabora
    location /collabora/ {
        proxy_pass http://localhost:9980/;
        proxy_set_header Host $host;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

Với setup này:
- Tất cả trên cùng domain → Không có CORS
- WOPI Base URL: `https://your-domain.com/api`
- Collabora URL: `https://your-domain.com/collabora`

## 📞 Cần hỗ trợ?

Gửi thông tin sau:

1. **Backend logs** (output khi start):
   ```
   🌐 WOPI Base URL: ...
   🌐 Host IP: ...
   ```

2. **Browser console errors** (F12 → Console tab)

3. **Output của các lệnh test**:
   ```bash
   curl http://localhost:8000/health
   curl http://localhost:9980
   ./test-setup.sh
   ```

4. **Hệ điều hành**: macOS / Linux / Windows

5. **Docker logs**:
   ```bash
   docker logs collabora-online
   ```
