# 🔐 Fix: Unauthorized WOPI Host Error

## Vấn đề

Lỗi: **"Unauthorized WOPI host. Please try again later and report to your administrator if the issue persists."**

## ✅ Tiến bộ!

Lỗi này KHÁC với lỗi trước:
- ✅ WebSocket connection: **WORKING**
- ✅ Collabora loads: **WORKING**  
- ✅ iframe renders: **WORKING**
- ❌ WOPI authorization: **FAILING**

## Nguyên nhân

Collabora có **WOPI host whitelist** để bảo mật. Chỉ các hosts trong whitelist mới được phép:
- Gọi WOPI endpoints (`/wopi/files/...`)
- Lấy file content
- Lưu changes

Backend của chúng ta (`172.20.10.3`) **KHÔNG** trong whitelist → Bị reject!

## 🔧 Giải pháp

### Option 1: Quick fix script (Khuyến nghị)

```bash
./fix-wopi-host.sh
```

### Option 2: Manual

```bash
# 1. Remove old container
docker rm -f collabora-online

# 2. Start with new config
docker-compose up -d

# 3. Wait 40 seconds
sleep 40

# 4. Test
# Access http://localhost:3000 and upload file
```

## 📝 Thay đổi trong config

**docker-compose.yml** đã được update:

```yaml
extra_params=--o:storage.wopi.host[0]=.*
```

`.*` = regex cho phép **TẤT CẢ** hosts (development only!)

### Production config (không dùng .*):

```yaml
extra_params=--o:storage.wopi.host[0]=172.20.10.3 --o:storage.wopi.host[1]=localhost
```

Chỉ allow cụ thể IP/hostname của backend.

## 🧪 Verify fix

### Test 1: Upload file

1. Access: `http://localhost:3000`
2. Upload `.doc` or `.docx` file
3. Document editor loads
4. **NO** "Unauthorized WOPI host" error

### Test 2: Check backend logs

```bash
tail -f backend.log
```

Phải thấy:
```
📨 GET /wopi/files/{id}
📨 GET /wopi/files/{id}/contents
```

**KHÔNG** thấy 401 errors.

### Test 3: Check Collabora logs

```bash
docker logs collabora-online | grep -i wopi
```

Tìm messages về WOPI requests. Không được thấy "unauthorized" hoặc "rejected".

### Test 4: Edit document

1. Document loads
2. Click vào document
3. Gõ text → Text appears
4. Changes auto-save

Backend logs phải có:
```
📨 POST /wopi/files/{id}/contents
```

## 🔍 Deep dive

### WOPI security model

Collabora bảo vệ documents bằng cách:

1. **Domain whitelist** - `domain=.*`
   - Frontend origins allowed to embed iframe

2. **WOPI host whitelist** - `storage.wopi.host[0]=.*`
   - Backend IPs allowed to call WOPI endpoints

3. **Access tokens** - JWT trong URL
   - Per-file, per-session authentication

Nếu thiếu bất kỳ layer nào → Rejected!

### Flow của WOPI request:

```
1. Browser loads iframe: http://localhost:9980/browser/dist/cool.html
2. Collabora JS makes WOPI call:
   GET http://172.20.10.3:8000/wopi/files/{id}?access_token=...
   
3. Collabora checks:
   - Is 172.20.10.3 in WOPI host whitelist? 
   - Is access_token valid?
   
4. If YES → Allow
   If NO → "Unauthorized WOPI host"
```

### Tại sao cần whitelist?

Bảo mật! Ngăn:
- Random servers gọi WOPI endpoints
- Unauthorized access to documents
- Data leaks

Trong development: `.*` OK
Trong production: Phải specify chính xác backend IPs

## 📊 Complete config reference

### Development (current setup):

```yaml
# docker-compose.yml
environment:
  - domain=.*                    # Allow all frontend origins
  - extra_params=--o:storage.wopi.host[0]=.*  # Allow all WOPI hosts
```

**Pros**: Flexible, easy development
**Cons**: Không secure cho production

### Production:

```yaml
environment:
  - domain=your-domain.com
  - extra_params=--o:storage.wopi.host[0]=your-backend-ip --o:storage.wopi.host[1]=your-backend-domain.com
```

**Pros**: Secure
**Cons**: Phải biết chính xác IPs/domains

### With reverse proxy:

```yaml
environment:
  - domain=your-domain.com
  - extra_params=--o:ssl.termination=true --o:storage.wopi.host[0]=127.0.0.1
```

WOPI requests đến từ proxy (127.0.0.1), không phải từ internet.

## ⚠️ Security notes

### Development (OK):

```yaml
domain=.*
storage.wopi.host[0]=.*
```

### Production (KHÔNG DÙNG .*):

```yaml
domain=app.yourcompany.com
storage.wopi.host[0]=192.168.1.100
storage.wopi.host[1]=backend.yourcompany.com
```

### Why?

`.*` allows:
- Any website embed Collabora
- Any server call WOPI endpoints
- Potential data leaks

Trong production, chỉ allow trusted hosts!

## ✅ Success checklist

- [ ] Container cũ đã xóa: `docker rm -f collabora-online`
- [ ] Config có `storage.wopi.host[0]=.*`
- [ ] Collabora restart: `docker-compose up -d`
- [ ] Wait 40 seconds
- [ ] Access `http://localhost:3000`
- [ ] Upload file
- [ ] NO "Unauthorized WOPI host" error
- [ ] Document editor loads
- [ ] Can type text
- [ ] Changes auto-save
- [ ] Backend logs: `POST /wopi/files/.../contents`

## 🆘 Nếu vẫn lỗi

### Check config trong container:

```bash
docker exec -it collabora-online grep -A 10 "storage.wopi" /etc/coolwsd/coolwsd.xml
```

Phải thấy:
```xml
<wopi>
  <host allow="true">.*</host>
</wopi>
```

### Check logs:

```bash
docker logs collabora-online 2>&1 | grep -i "wopi\|unauthorized\|host"
```

### Test WOPI endpoint trực tiếp:

```bash
# Get a file_id and access_token from browser console
FILE_ID="your-file-id"
TOKEN="your-access-token"

# Test from host
curl -v "http://172.20.10.3:8000/wopi/files/$FILE_ID?access_token=$TOKEN"

# Test from container
docker exec -it collabora-online curl "http://172.20.10.3:8000/wopi/files/$FILE_ID?access_token=$TOKEN"
```

Both should return JSON file info, không được 401/403.

### Nuclear option:

```bash
# Complete clean
docker rm -f collabora-online
docker system prune -f

# Verify config
cat docker-compose.yml | grep "storage.wopi"

# Should see: --o:storage.wopi.host[0]=.*

# Fresh start
docker-compose up -d
sleep 60
```

---

**TL;DR:**

Lỗi = Backend IP không trong WOPI whitelist.

Fix:
1. `docker rm -f collabora-online`
2. `./fix-wopi-host.sh`
3. Upload file
4. ✅ Works!

Config change: `--o:storage.wopi.host[0]=.*` 🎉
