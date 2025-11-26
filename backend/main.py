from fastapi import FastAPI, HTTPException, UploadFile, File, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse, Response
from pydantic import BaseModel
import os
import uuid
import httpx
from typing import Optional
import time
import jwt
from datetime import datetime, timedelta

app = FastAPI(title="Collabora Demo API")

# Cấu hình CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000", 
        "http://localhost:5173",
        "http://127.0.0.1:3000",
        "http://127.0.0.1:5173",
        "http://172.20.10.3:3000"  # IP của bạn
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["*"]
)

# Middleware để log requests
@app.middleware("http")
async def log_requests(request: Request, call_next):
    print(f"📨 {request.method} {request.url.path}")
    response = await call_next(request)
    # Thêm CSP headers để cho phép iframe từ Collabora
    response.headers["Content-Security-Policy"] = (
        "frame-ancestors 'self' http://localhost:9980 http://localhost:3000 http://172.20.10.3:3000; "
        "frame-src 'self' http://localhost:9980;"
    )
    return response

# Cấu hình
COLLABORA_URL = os.getenv("COLLABORA_URL", "http://localhost:9980")

# Sử dụng host.docker.internal để Collabora trong Docker có thể truy cập host
# Điều này work tốt hơn trên Mac/Windows so với việc dùng IP thực
WOPI_BASE_URL = os.getenv("WOPI_BASE_URL", "http://host.docker.internal:8000")
STORAGE_PATH = "/tmp/collabora_files"
SECRET_KEY = "your-secret-key-change-this-in-production"

print(f"🌐 WOPI Base URL: {WOPI_BASE_URL}")
print(f"🌐 Collabora URL: {COLLABORA_URL}")

# Tạo thư mục lưu trữ
os.makedirs(STORAGE_PATH, exist_ok=True)

# Lưu trữ thông tin file trong memory (trong production nên dùng database)
file_storage = {}

class FileInfo(BaseModel):
    file_id: str
    filename: str
    size: int
    owner: str
    version: int
    last_modified: int

class WopiFileInfo(BaseModel):
    BaseFileName: str
    Size: int
    UserId: str
    UserFriendlyName: str
    UserCanWrite: bool
    Version: int
    LastModifiedTime: str

def generate_access_token(file_id: str, user_id: str = "demo_user") -> str:
    """Tạo JWT access token cho WOPI"""
    payload = {
        "file_id": file_id,
        "user_id": user_id,
        "exp": datetime.utcnow() + timedelta(hours=24)
    }
    return jwt.encode(payload, SECRET_KEY, algorithm="HS256")

def verify_access_token(access_token: str) -> dict:
    """Xác thực access token"""
    try:
        payload = jwt.decode(access_token, SECRET_KEY, algorithms=["HS256"])
        return payload
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=401, detail="Token expired")
    except jwt.InvalidTokenError:
        raise HTTPException(status_code=401, detail="Invalid token")

@app.get("/")
async def root():
    return {"message": "Collabora Demo API", "status": "running"}

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "collabora_url": COLLABORA_URL,
        "wopi_base_url": WOPI_BASE_URL
    }

@app.get("/discovery")
async def get_discovery():
    """Lấy thông tin discovery từ Collabora"""
    try:
        async with httpx.AsyncClient(timeout=30.0) as client:
            # Try different discovery endpoints
            urls_to_try = [
                f"{COLLABORA_URL}/hosting/discovery",
                f"{COLLABORA_URL}/discovery"
            ]
            
            for url in urls_to_try:
                try:
                    print(f"🔍 Trying discovery URL: {url}")
                    response = await client.get(url)
                    if response.status_code == 200:
                        print(f"✅ Discovery successful from: {url}")
                        return JSONResponse(content=response.json())
                except:
                    continue
            
            raise HTTPException(status_code=500, detail="Cannot get discovery info from Collabora")
    except Exception as e:
        print(f"❌ Discovery error: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Cannot connect to Collabora: {str(e)}")

@app.get("/collabora/check")
async def check_collabora():
    """Kiểm tra Collabora có chạy không"""
    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            response = await client.get(COLLABORA_URL)
            return {
                "status": "online",
                "collabora_url": COLLABORA_URL,
                "status_code": response.status_code
            }
    except Exception as e:
        return {
            "status": "offline",
            "collabora_url": COLLABORA_URL,
            "error": str(e)
        }

@app.post("/upload")
async def upload_file(file: UploadFile = File(...)):
    """Upload file mới"""
    try:
        print(f"📤 Uploading file: {file.filename}")
        
        # Tạo file ID
        file_id = str(uuid.uuid4())
        
        # Lưu file
        file_path = os.path.join(STORAGE_PATH, file_id)
        content = await file.read()
        
        print(f"📦 File size: {len(content)} bytes")
        
        with open(file_path, "wb") as f:
            f.write(content)
        
        # Lưu metadata
        file_info = FileInfo(
            file_id=file_id,
            filename=file.filename or "document.docx",
            size=len(content),
            owner="Demo User",
            version=1,
            last_modified=int(time.time())
        )
        file_storage[file_id] = file_info
        
        # Tạo access token
        access_token = generate_access_token(file_id)
        
        print(f"✅ File uploaded successfully: {file_id}")
        
        return {
            "file_id": file_id,
            "filename": file_info.filename,
            "access_token": access_token
        }
    except Exception as e:
        print(f"❌ Upload error: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/create")
async def create_file(filename: str = "new_document.docx"):
    """Tạo file trống mới"""
    try:
        file_id = str(uuid.uuid4())
        file_path = os.path.join(STORAGE_PATH, file_id)
        
        # Tạo file trống
        # Trong thực tế, bạn nên tạo template file phù hợp với loại file
        with open(file_path, "wb") as f:
            f.write(b"")
        
        # Lưu metadata
        file_info = FileInfo(
            file_id=file_id,
            filename=filename,
            size=0,
            owner="Demo User",
            version=1,
            last_modified=int(time.time())
        )
        file_storage[file_id] = file_info
        
        # Tạo access token
        access_token = generate_access_token(file_id)
        
        return {
            "file_id": file_id,
            "filename": file_info.filename,
            "access_token": access_token
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# WOPI Endpoints
@app.get("/wopi/files/{file_id}")
async def wopi_check_file_info(file_id: str, access_token: str):
    """WOPI CheckFileInfo endpoint"""
    try:
        # Verify token
        verify_access_token(access_token)
        
        # Get file info
        if file_id not in file_storage:
            raise HTTPException(status_code=404, detail="File not found")
        
        file_info = file_storage[file_id]
        
        # Return WOPI format
        wopi_info = WopiFileInfo(
            BaseFileName=file_info.filename,
            Size=file_info.size,
            UserId="demo_user",
            UserFriendlyName="Demo User",
            UserCanWrite=True,
            Version=file_info.version,
            LastModifiedTime=datetime.fromtimestamp(file_info.last_modified).isoformat() + "Z"
        )
        
        return wopi_info.model_dump()
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/wopi/files/{file_id}/contents")
async def wopi_get_file(file_id: str, access_token: str):
    """WOPI GetFile endpoint"""
    try:
        # Verify token
        verify_access_token(access_token)
        
        # Get file
        file_path = os.path.join(STORAGE_PATH, file_id)
        if not os.path.exists(file_path):
            raise HTTPException(status_code=404, detail="File not found")
        
        return FileResponse(file_path)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/wopi/files/{file_id}/contents")
async def wopi_put_file(file_id: str, access_token: str, request_body: bytes = File(...)):
    """WOPI PutFile endpoint"""
    try:
        # Verify token
        verify_access_token(access_token)
        
        # Save file
        file_path = os.path.join(STORAGE_PATH, file_id)
        
        with open(file_path, "wb") as f:
            f.write(request_body)
        
        # Update metadata
        if file_id in file_storage:
            file_storage[file_id].size = len(request_body)
            file_storage[file_id].version += 1
            file_storage[file_id].last_modified = int(time.time())
        
        return {"status": "success"}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/wopi/url")
async def get_wopi_url(file_id: str, access_token: str):
    """Lấy URL để mở file trong Collabora"""
    try:
        # Verify token
        verify_access_token(access_token)
        
        if file_id not in file_storage:
            raise HTTPException(status_code=404, detail="File not found")
        
        file_info = file_storage[file_id]
        
        # Xác định loại file và action URL
        filename = file_info.filename.lower()
        
        # Determine extension and action
        if filename.endswith('.docx'):
            extension = 'docx'
            action_url = 'loleaflet'  # hoặc 'browser' tùy version
        elif filename.endswith('.doc'):
            extension = 'doc'
            action_url = 'loleaflet'
        elif filename.endswith('.xlsx'):
            extension = 'xlsx'
            action_url = 'loleaflet'
        elif filename.endswith('.xls'):
            extension = 'xls'
            action_url = 'loleaflet'
        elif filename.endswith('.pptx'):
            extension = 'pptx'
            action_url = 'loleaflet'
        elif filename.endswith('.ppt'):
            extension = 'ppt'
            action_url = 'loleaflet'
        else:
            extension = 'docx'  # default
            action_url = 'loleaflet'
        
        # Build WOPI URL với encoding đúng
        wopi_src = f"{WOPI_BASE_URL}/wopi/files/{file_id}"
        
        # URL encode WOPISrc - chỉ encode query string, không encode protocol và path
        from urllib.parse import quote
        # Safe characters: don't encode :// and /
        encoded_wopi_src = quote(wopi_src, safe=':/')
        
        # Modern Collabora URL
        collabora_url = f"{COLLABORA_URL}/browser/dist/cool.html?WOPISrc={encoded_wopi_src}&access_token={access_token}"
        
        print(f"🔗 Collabora URL: {collabora_url}")
        print(f"🔗 WOPI Source: {wopi_src}")
        print(f"🔗 Encoded WOPI: {encoded_wopi_src}")
        
        return {
            "collabora_url": collabora_url,
            "wopi_src": wopi_src
        }
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error getting WOPI URL: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
