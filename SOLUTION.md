# 🎯 FINAL SOLUTION - WebSocket Error

## Vấn đề gốc

Lỗi: **"Failed to establish socket connection... The reverse proxy might be misconfigured"**

## Nguyên nhân

Collabora được config với `ssl.termination=true`, nghĩa là nó **EXPECT** có một reverse proxy (Nginx/Apache) ở phía trước.

Nhưng trong setup của chúng ta:
- ❌ Không có reverse proxy
- ❌ Truy cập trực tiếp vào Collabora port 9980
- ❌ Collabora đợi WebSocket upgrade headers từ proxy → Không có → Fail!

## ✅ Giải pháp

**Tắt `ssl.termination`** vì không dùng reverse proxy.

### Thay đổi trong docker-compose.yml:

**Before:**
```yaml
extra_params=--o:ssl.enable=false --o:ssl.termination=true
```

**After:**
```yaml
extra_params=--o:ssl.enable=false
# Removed: ssl.termination=true
```

## 🚀 Cách fix

### Option 1: Dùng script (Khuyến nghị)

```bash
# Xóa container cũ
docker rm -f collabora-online

# Chạy script
./start-final.sh
```

Script sẽ:
1. Clean up containers cũ
2. Start Collabora với config mới
3. Start Backend + Frontend
4. Test connections

### Option 2: Manual

```bash
# 1. Remove old container
docker rm -f collabora-online

# 2. Start with new config
docker-compose up -d

# 3. Wait 40 seconds
sleep 40

# 4. Start Backend
cd backend
source venv/bin/activate
uvicorn main:app --reload --host 0.0.0.0 --port 8000 &

# 5. Start Frontend
cd ../frontend
npm run dev &

# 6. Access
# http://localhost:3000
```

## 📊 Verify

### Test 1: Collabora response

```bash
curl http://localhost:9980
```

Kết quả: `OK`

### Test 2: Upload file

1. Truy cập: `http://localhost:3000`
2. Upload file `.doc` hoặc `.docx`
3. Document editor phải load

### Test 3: WebSocket connection

F12 → Network tab → WS filter

Phải thấy:
```
ws://localhost:9980/cool/.../ws
Status: 101 Switching Protocols
```

**KHÔNG** được thấy errors về "reverse proxy".

### Test 4: Backend logs

```bash
tail -f backend.log
```

Sau khi upload, phải thấy:
```
📨 GET /wopi/files/{id}
📨 GET /wopi/files/{id}/contents
```

## 🔍 Giải thích

### Với reverse proxy (Production):

```
Browser → Nginx (443) → Collabora (9980 HTTP)
          ↑
          ssl.termination=true
```

Nginx handle:
- SSL/TLS encryption
- WebSocket upgrade headers
- Load balancing

### Không reverse proxy (Development - Setup của chúng ta):

```
Browser → Collabora (9980 HTTP)
          ↑
          ssl.termination=false
```

Collabora tự handle WebSocket trực tiếp.

## ⚠️ Important Notes

### 1. Phải dùng localhost

```bash
✅ http://localhost:3000
❌ http://172.20.10.3:3000
```

Lý do: CSP frame-ancestors được config cho `localhost`.

### 2. Đợi Collabora start hoàn tất

Collabora cần 30-40 giây để khởi động đầy đủ. Đừng vội upload file ngay!

### 3. Clear browser cache

Sau khi fix, clear cache:
```
Cmd+Shift+R (Mac)
Ctrl+Shift+R (Windows)
```

## 🎯 Production Setup (Bonus)

Nếu deploy production, NÊN dùng reverse proxy:

### Nginx config:

```nginx
server {
    listen 443 ssl;
    server_name your-domain.com;

    ssl_certificate /path/to/cert;
    ssl_certificate_key /path/to/key;

    # Main websocket
    location ~ ^/cool/(.*)/ws$ {
        proxy_pass http://127.0.0.1:9980;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "Upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 36000s;
    }

    # Static files
    location ^~ /browser {
        proxy_pass http://127.0.0.1:9980;
        proxy_set_header Host $host;
    }

    # WOPI endpoints
    location ~ ^/(c|l)ool {
        proxy_pass http://127.0.0.1:9980;
        proxy_set_header Host $host;
    }

    # Backend API
    location /wopi/ {
        proxy_pass http://localhost:8000/wopi/;
        proxy_set_header Host $host;
    }

    # Frontend
    location / {
        proxy_pass http://localhost:3000;
    }
}
```

### Collabora config với proxy:

```yaml
# docker-compose.yml
environment:
  - extra_params=--o:ssl.enable=false --o:ssl.termination=true
  - domain=your-domain.com
```

Với setup này, mọi thứ qua HTTPS port 443, không cần expose port 9980.

## ✅ Success Checklist

- [ ] Container cũ đã bị xóa
- [ ] `docker-compose.yml` không có `ssl.termination=true`
- [ ] Collabora start thành công (curl http://localhost:9980 → OK)
- [ ] Backend start thành công
- [ ] Frontend start thành công  
- [ ] Truy cập `http://localhost:3000`
- [ ] Upload file
- [ ] Document editor loads (không có error popup)
- [ ] Có thể gõ text vào document
- [ ] Backend logs hiển thị WOPI calls

## 🆘 Nếu vẫn lỗi

### Check Docker logs:

```bash
docker logs collabora-online 2>&1 | grep -i "error\|fail\|ssl"
```

Không được thấy errors về SSL hoặc termination.

### Check config:

```bash
docker exec -it collabora-online cat /etc/coolwsd/coolwsd.xml | grep -i termination
```

Phải thấy:
```xml
<termination desc="..." type="bool">false</termination>
```

### Fresh start:

```bash
# Nuclear option
docker rm -f collabora-online
docker system prune -f
docker-compose up -d

# Wait 60 seconds!
sleep 60

# Try again
```

---

**TL;DR:**

1. `docker rm -f collabora-online`
2. `./start-final.sh`
3. Wait 40 seconds
4. Access `http://localhost:3000`
5. Upload file
6. ✅ Done!

Vấn đề là **ssl.termination=true** khi không có reverse proxy. Fix = remove flag đó! 🚀
