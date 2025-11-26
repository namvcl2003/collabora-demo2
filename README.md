# 🔥 Collabora Online Demo với FastAPI và React

Demo đơn giản để tích hợp trình soạn thảo văn bản Collabora Online với FastAPI backend và React frontend.

## 🎯 Tính năng

- ✅ Tạo tài liệu mới (Word, Excel, PowerPoint)
- ✅ Upload và chỉnh sửa tài liệu có sẵn
- ✅ Chỉnh sửa trực tiếp trong trình duyệt
- ✅ Tự động lưu thay đổi
- ✅ Giao diện đẹp, dễ sử dụng
- ✅ Hỗ trợ WOPI protocol

## 📋 Yêu cầu

- Python 3.8+
- Node.js 16+
- Docker & Docker Compose
- npm hoặc yarn

## 🚀 Cài đặt & Chạy

### ⚡ Cách nhanh nhất

```bash
./restart.sh
```

Script này sẽ tự động setup và start tất cả services với config đúng.

Sau đó truy cập: **http://localhost:3000**

### 🔧 Hoặc làm từng bước

### 1. Clone hoặc tải project

```bash
cd collabora-demo
```

### 2. Khởi động Collabora Online

```bash
docker-compose up -d
```

Đợi khoảng 30 giây để Collabora khởi động hoàn tất.

Kiểm tra: Truy cập http://localhost:9980 - nếu thấy trang Collabora là thành công.

### 3. Cài đặt và chạy Backend

```bash
cd backend

# Tạo virtual environment (khuyến nghị)
python -m venv venv
source venv/bin/activate  # Linux/Mac
# hoặc
venv\Scripts\activate  # Windows

# Cài đặt dependencies
pip install -r requirements.txt

# Chạy server
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Backend sẽ chạy tại: http://localhost:8000

### 4. Cài đặt và chạy Frontend

Mở terminal mới:

```bash
cd frontend

# Cài đặt dependencies
npm install

# Chạy dev server
npm run dev
```

Frontend sẽ chạy tại: http://localhost:3000

## 🎮 Sử dụng

1. Truy cập http://localhost:3000
2. Chọn "Tạo tài liệu mới" hoặc "Tải lên tài liệu"
3. Chỉnh sửa tài liệu trong trình soạn thảo Collabora
4. Thay đổi được tự động lưu

## 🏗️ Kiến trúc

```
┌─────────────┐      ┌──────────────┐      ┌─────────────────┐
│   Browser   │ ───> │   Frontend   │ ───> │    Backend      │
│  (React)    │ <─── │ (port 3000)  │ <─── │  (FastAPI)      │
└─────────────┘      └──────────────┘      └─────────────────┘
                                                    │
                                                    ▼
                                            ┌─────────────────┐
                                            │   Collabora     │
                                            │   Online        │
                                            │  (port 9980)    │
                                            └─────────────────┘
```

### WOPI Protocol Flow

1. User upload/tạo file → Backend lưu file và trả về file_id + access_token
2. Frontend gọi `/wopi/url` để lấy Collabora URL
3. Collabora iframe load và gọi các WOPI endpoints:
   - `GET /wopi/files/{file_id}` - Lấy thông tin file
   - `GET /wopi/files/{file_id}/contents` - Lấy nội dung file
   - `POST /wopi/files/{file_id}/contents` - Lưu thay đổi

## 📁 Cấu trúc thư mục

```
collabora-demo/
├── backend/
│   ├── main.py              # FastAPI application
│   └── requirements.txt     # Python dependencies
├── frontend/
│   ├── src/
│   │   ├── components/
│   │   │   ├── CollaboraEditor.jsx
│   │   │   └── CollaboraEditor.css
│   │   ├── App.jsx
│   │   ├── App.css
│   │   ├── main.jsx
│   │   └── index.css
│   ├── index.html
│   ├── vite.config.js
│   └── package.json
├── docker-compose.yml       # Collabora container
└── README.md
```

## 🔧 API Endpoints

### Backend API

- `GET /` - Health check
- `GET /discovery` - Lấy Collabora discovery info
- `POST /create?filename=name.docx` - Tạo file mới
- `POST /upload` - Upload file
- `GET /wopi/url?file_id={id}&access_token={token}` - Lấy Collabora URL

### WOPI Endpoints

- `GET /wopi/files/{file_id}?access_token={token}` - CheckFileInfo
- `GET /wopi/files/{file_id}/contents?access_token={token}` - GetFile
- `POST /wopi/files/{file_id}/contents?access_token={token}` - PutFile

## 🔒 Bảo mật

⚠️ **Lưu ý**: Đây là demo đơn giản, không nên dùng trong production!

Cần cải thiện:
- Thay đổi `SECRET_KEY` trong `main.py`
- Implement proper authentication
- Sử dụng HTTPS
- Thêm rate limiting
- Validate file types
- Database thay vì in-memory storage
- Proper error handling

## 🐛 Xử lý lỗi thường gặp

## 🐛 Xử lý lỗi thường gặp

### Lỗi: CORS (Access-Control-Allow-Origin)

**Triệu chứng**: Console hiện lỗi "has been blocked by CORS policy"

**Nguyên nhân**: Frontend và Backend chạy trên các origin khác nhau

**Giải pháp**:

1. **Đảm bảo backend chạy với host 0.0.0.0**:
```bash
cd backend
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

2. **Nếu frontend chạy trên IP cụ thể** (ví dụ: 172.20.10.3):

Tạo file `frontend/.env`:
```env
VITE_API_URL=http://YOUR_IP:8000
```

Restart frontend:
```bash
cd frontend
npm run dev
```

3. **Test CORS setup**:
```bash
./test-setup.sh
```

Xem thêm chi tiết trong [TROUBLESHOOTING.md](TROUBLESHOOTING.md)

### Lỗi: Cannot connect to Collabora

**Nguyên nhân**: Collabora chưa khởi động hoặc chưa sẵn sàng

**Giải pháp**:
```bash
# Kiểm tra container
docker ps

# Xem logs
docker logs collabora-online

# Restart nếu cần
docker-compose restart
```

### Lỗi: CORS

**Nguyên nhân**: Frontend chạy trên port khác với backend

**Giải pháp**: Đảm bảo CORS đã được cấu hình trong `main.py`:
```python
allow_origins=["http://localhost:3000", "http://localhost:5173"]
```

### Lỗi: Token expired

**Nguyên nhân**: Access token hết hạn (24 giờ)

**Giải pháp**: Tải lại trang và tạo/upload file mới

## 🎨 Tùy chỉnh

### Thay đổi port Backend

Sửa trong `backend/main.py`:
```python
uvicorn.run(app, host="0.0.0.0", port=8080)  # Thay 8000 → 8080
```

Và cập nhật `frontend/src/App.jsx`:
```javascript
const API_URL = 'http://localhost:8080';  // Thay 8000 → 8080
```

### Thay đổi port Frontend

Sửa trong `frontend/vite.config.js`:
```javascript
server: {
  port: 3001  // Thay 3000 → 3001
}
```

### Thêm loại file hỗ trợ

Sửa trong `frontend/src/App.jsx`:
```javascript
accept=".doc,.docx,.xls,.xlsx,.ppt,.pptx,.odt,.ods,.odp,.txt,.rtf"
```

## 📚 Tài liệu tham khảo

- [Collabora Online Documentation](https://sdk.collaboraonline.com/)
- [WOPI Protocol Specification](https://learn.microsoft.com/en-us/microsoft-365/cloud-storage-partner-program/rest/)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [React Documentation](https://react.dev/)

## 📝 License

MIT License - Tự do sử dụng cho mục đích học tập và phát triển.

## 🙏 Credits

- Collabora Online - Open source office suite
- FastAPI - Modern Python web framework
- React - JavaScript library for building UIs
- Vite - Next generation frontend tooling

## 💡 Mở rộng

Ý tưởng để phát triển thêm:

- [ ] Thêm authentication với JWT
- [ ] Lưu file vào database thay vì filesystem
- [ ] Multi-user collaboration
- [ ] Version history
- [ ] Comments và suggestions
- [ ] Export to PDF
- [ ] File sharing với permissions
- [ ] Real-time presence indicators
- [ ] Mobile responsive

---

Chúc bạn code vui vẻ! 🚀
