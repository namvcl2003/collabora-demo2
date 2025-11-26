# 🔧 Hướng dẫn xử lý lỗi CORS

## Vấn đề bạn đang gặp

### 1. Lỗi CORS
Lỗi CORS xảy ra khi frontend (chạy trên một origin) cố gắng gọi API backend (chạy trên origin khác).

### 2. Lỗi CSP (Content Security Policy)
Lỗi "violates the following Content Security Policy directive: frame-ancestors" xảy ra khi:
- Collabora iframe bị chặn bởi CSP
- Browser không cho phép embed iframe từ Collabora

### 3. Lỗi "localhost đã từ chối kết nối"
Xảy ra khi Collabora (chạy trong Docker) không thể kết nối đến backend trên localhost của host.

## Giải pháp toàn diện

## Giải pháp toàn diện

### ⚡ Cách nhanh nhất: Dùng script restart

```bash
./stop.sh      # Dừng tất cả services
./restart.sh   # Khởi động lại với config đúng
```

Script này sẽ tự động:
- ✅ Detect IP của máy host
- ✅ Config Collabora cho phép domain của bạn
- ✅ Start backend với IP đúng
- ✅ Tạo .env file cho frontend
- ✅ Start tất cả services với config phù hợp

### 🔧 Hoặc làm thủ công:

### Bước 1: Dừng tất cả services

```bash
# Dừng backend (Ctrl+C)
# Chạy lại
cd backend
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Bước 3: Kiểm tra kết nối

Mở browser console và test:

```javascript
// Test CORS
fetch('http://localhost:8000/health')
  .then(r => r.json())
  .then(d => console.log(d))
  .catch(e => console.error(e))
```

## Nếu vẫn lỗi

### Option 1: Dùng .env file

Tạo file `frontend/.env`:

```env
VITE_API_URL=http://172.20.10.3:8000
```

Sau đó restart frontend.

### Option 2: Chạy backend với host 0.0.0.0

```bash
cd backend
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Điều này cho phép backend nhận requests từ mọi network interface.

### Option 3: Dùng proxy trong Vite

Cập nhật `frontend/vite.config.js`:

```javascript
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  server: {
    port: 3000,
    host: true,
    proxy: {
      '/api': {
        target: 'http://localhost:8000',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api/, '')
      }
    }
  }
})
```

Sau đó thay đổi API_URL trong `App.jsx`:

```javascript
const API_URL = '/api'
```

## Kiểm tra chi tiết

### 1. Kiểm tra backend có chạy không

```bash
curl http://localhost:8000/health
```

Kết quả mong đợi:
```json
{
  "status": "healthy",
  "collabora_url": "http://localhost:9980",
  "wopi_base_url": "http://localhost:8000"
}
```

### 2. Kiểm tra CORS headers

```bash
curl -H "Origin: http://localhost:3000" \
     -H "Access-Control-Request-Method: POST" \
     -H "Access-Control-Request-Headers: Content-Type" \
     -X OPTIONS \
     http://localhost:8000/upload \
     -v
```

Phải thấy headers:
- `Access-Control-Allow-Origin: http://localhost:3000`
- `Access-Control-Allow-Methods: *`
- `Access-Control-Allow-Headers: *`

### 3. Kiểm tra Collabora

```bash
curl http://localhost:9980
```

Phải thấy HTML response từ Collabora.

## Debug logs

Backend đã được thêm logging. Xem terminal backend khi upload file:

```
📨 POST /upload
📤 Uploading file: document.docx
📦 File size: 12345 bytes
✅ File uploaded successfully: abc-123-def
```

## Lỗi thường gặp

### 1. "Network Error"

**Nguyên nhân**: Backend không chạy hoặc sai URL

**Giải pháp**: 
- Kiểm tra backend đang chạy: `curl http://localhost:8000/health`
- Kiểm tra URL trong frontend đúng không

### 2. "CORS policy: No 'Access-Control-Allow-Origin'"

**Nguyên nhân**: Backend chưa config CORS cho origin của frontend

**Giải pháp**: Thêm origin vào `allow_origins` trong backend

### 3. "Mixed Content"

**Nguyên nhân**: Frontend dùng HTTPS nhưng backend dùng HTTP

**Giải pháp**: Dùng cùng protocol (HTTP hoặc HTTPS)

## Khuyến nghị

Để tránh lỗi CORS trong development:

1. **Chạy tất cả trên localhost**
   - Backend: `http://localhost:8000`
   - Frontend: `http://localhost:3000`
   - Collabora: `http://localhost:9980`

2. **Hoặc dùng Vite proxy** (như Option 3 ở trên)

3. **Trong production**: Dùng Nginx reverse proxy cho tất cả services

## Cấu hình Nginx (cho production)

```nginx
server {
    listen 80;
    server_name your-domain.com;

    # Frontend
    location / {
        root /var/www/frontend/dist;
        try_files $uri $uri/ /index.html;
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
    }
}
```

Với cấu hình này, không còn vấn đề CORS vì tất cả chạy trên cùng domain.

---

Nếu vẫn gặp vấn đề, hãy gửi:
1. Screenshot console errors đầy đủ
2. Logs từ backend terminal
3. Output của: `curl http://localhost:8000/health`
