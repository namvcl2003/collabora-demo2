# ⚡ QUICK START GUIDE

## 🎯 Mục tiêu

Chạy được Collabora Demo trong 5 phút!

## 📋 Yêu cầu

- ✅ Docker Desktop đang chạy
- ✅ Python 3.8+ installed
- ✅ Node.js 16+ installed

## 🚀 3 bước đơn giản

### Bước 1: Download & Extract

```bash
cd collabora-demo
```

### Bước 2: Chạy script

```bash
./restart.sh
```

⏳ Đợi khoảng 30-40 giây...

### Bước 3: Mở browser

Truy cập: **http://localhost:3000**

✅ Done! 🎉

## 🎮 Sử dụng

1. Click **"Tạo tài liệu mới"** hoặc **"Tải lên tài liệu"**
2. Chỉnh sửa trong Collabora Online
3. Thay đổi được tự động lưu

## ⚠️ Nếu gặp lỗi

### Lỗi: Docker không chạy

```bash
# macOS
open -a Docker

# Hoặc khởi động Docker Desktop từ Applications
```

### Lỗi: Port đã được dùng

```bash
# Dừng services cũ
./stop.sh

# Thử lại
./restart.sh
```

### Lỗi: Collabora không load

Đợi thêm 30 giây, Collabora mất thời gian khởi động.

Kiểm tra:
```bash
curl http://localhost:9980
```

Nếu không có response, restart Docker:
```bash
docker-compose restart
```

## 🔍 Kiểm tra setup

```bash
./test-setup.sh
```

Sẽ test:
- ✅ Backend (port 8000)
- ✅ Collabora (port 9980)  
- ✅ Frontend (port 3000)
- ✅ CORS configuration

## 📊 URLs quan trọng

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8000
- **Backend Docs**: http://localhost:8000/docs
- **Collabora**: http://localhost:9980

## 🛑 Dừng services

```bash
./stop.sh
```

## 📚 Tài liệu chi tiết

- [README.md](README.md) - Hướng dẫn đầy đủ
- [TROUBLESHOOTING-v2.md](TROUBLESHOOTING-v2.md) - Xử lý lỗi

## 💡 Tips

### Xem logs

```bash
# Backend
tail -f backend/backend.log

# Frontend  
tail -f frontend/frontend.log

# Collabora
docker logs -f collabora-online
```

### Restart một service

```bash
# Backend only
cd backend
pkill -f uvicorn
uvicorn main:app --reload --host 0.0.0.0 --port 8000

# Frontend only
cd frontend
pkill -f "npm run dev"
npm run dev

# Collabora only
docker-compose restart
```

### Clear cache

```bash
# Backend
rm -rf backend/__pycache__

# Frontend
cd frontend
rm -rf node_modules/.vite
npm run dev
```

## ❓ FAQ

**Q: Tại sao phải truy cập qua localhost:3000?**

A: Collabora được config với domain `localhost`. Nếu dùng IP sẽ bị reject.

**Q: Có thể dùng file .docx của Microsoft Word không?**

A: Có! Upload bất kỳ file .docx, .xlsx, .pptx nào.

**Q: File được lưu ở đâu?**

A: Trong `/tmp/collabora_files`. Đây là demo, trong production nên lưu vào database.

**Q: Có thể nhiều người cùng chỉnh sửa không?**

A: Demo này chỉ single-user. Để có multi-user collaboration, cần implement thêm logic.

**Q: Port 8000/3000/9980 đã được dùng?**

A: Sửa trong:
- Backend: `backend/main.py` (dòng cuối)
- Frontend: `frontend/vite.config.js`
- Collabora: `docker-compose.yml`

---

🎉 **Chúc bạn code vui vẻ!** 🚀
