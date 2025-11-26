# ⚡ QUICK FIX - WebSocket Error

## Vấn đề

Bạn thấy lỗi:
```
Failed to establish socket connection or socket connection closed unexpectedly.
```

## ✅ Tests đã pass:

- Backend health: ✅ OK
- Collabora online: ✅ OK  
- WOPI from container: ✅ OK
- Collabora URL: ✅ `/browser/dist/cool.html` works

## ❌ Vấn đề thực sự

**CSP frame-ancestors không cho phép IP 172.20.10.3**

Xem CSP header từ Collabora:
```
frame-ancestors http://localhost:3000 localhost:*
```

Nhưng frontend đang chạy trên: `http://172.20.10.3:3000`

→ Browser block iframe!

## 🔧 Giải pháp

### Option 1: Truy cập qua localhost (Nhanh nhất)

```bash
# Thay vì truy cập:
# http://172.20.10.3:3000

# Hãy truy cập:
http://localhost:3000
```

✅ **DONE!** Không cần làm gì thêm.

---

### Option 2: Cập nhật Collabora config (Nếu muốn dùng IP)

```bash
# 1. Stop container
docker-compose down

# 2. File docker-compose.yml ĐÃ ĐƯỢC CẬP NHẬT
#    - domain=.*  (allow tất cả domains)
#    - frame_ancestors=*  (allow tất cả origins)

# 3. Restart
docker-compose up -d

# 4. Đợi 30 giây
sleep 30

# 5. Test lại
```

**⚠️ Lưu ý**: `domain=.*` và `frame_ancestors=*` chỉ dùng cho development! 
Trong production phải specify chính xác domain.

---

## 🎯 Recommended: Option 1

Đơn giản nhất: **Truy cập http://localhost:3000**

Browser sẽ:
1. Load frontend từ localhost:3000 ✅
2. Call API → 172.20.10.3:8000 ✅
3. Embed Collabora iframe → localhost:9980 ✅
4. Collabora CSP cho phép localhost ✅

Everything works! 🎉

---

## 📊 Verify

Sau khi áp dụng giải pháp:

1. **Truy cập:** `http://localhost:3000`
2. **Upload file**
3. **Check console** - không còn CSP error
4. **Collabora loads** - thấy document editor

### Browser Network tab (F12):

Phải thấy:
```
GET /browser/dist/cool.html?WOPISrc=... - 200 OK
WS ws://localhost:9980/... - 101 Switching Protocols
GET /wopi/files/{id} - 200 OK
GET /wopi/files/{id}/contents - 200 OK
```

### Backend logs:

```
🔗 Collabora URL: http://localhost:9980/browser/dist/cool.html?WOPISrc=...
🔗 WOPI Source: http://172.20.10.3:8000/wopi/files/...
📨 GET /wopi/files/{id}
📨 GET /wopi/files/{id}/contents
```

---

## 🚨 Nếu Option 2 vẫn không work

### Kiểm tra CSP headers mới:

```bash
curl -I http://localhost:9980/browser/dist/cool.html | grep -i "frame-ancestors"
```

Phải thấy:
```
frame-ancestors * 
```

Hoặc:
```
frame-ancestors http://localhost:3000 http://172.20.10.3:3000
```

### Check logs:

```bash
docker logs collabora-online 2>&1 | grep -i "frame\|csp\|cors"
```

### Restart từ đầu:

```bash
docker rm -f collabora-online
docker-compose up -d
```

Đợi 30 giây, thử lại.

---

## ✅ Success!

Khi thành công, bạn sẽ thấy:

1. Document editor loads đầy đủ
2. Có thể click vào và gõ text
3. Không có error popups
4. Status bar hiển thị "Connected" hoặc "Saved"

---

**TL;DR: Truy cập http://localhost:3000 thay vì dùng IP** 🚀
