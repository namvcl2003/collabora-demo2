import React, { useState } from 'react';
import axios from 'axios';
import './App.css';
import CollaboraEditor from './components/CollaboraEditor';

const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:8000';

function App() {
  const [fileId, setFileId] = useState(null);
  const [accessToken, setAccessToken] = useState(null);
  const [filename, setFilename] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  // Tạo file mới
  const handleCreateFile = async () => {
    setLoading(true);
    setError(null);
    try {
      const response = await axios.post(`${API_URL}/create`, null, {
        params: { filename: 'tai_lieu_moi.docx' }
      });
      
      setFileId(response.data.file_id);
      setAccessToken(response.data.access_token);
      setFilename(response.data.filename);
    } catch (err) {
      setError('Lỗi khi tạo file: ' + (err.response?.data?.detail || err.message));
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  // Upload file
  const handleFileUpload = async (event) => {
    const file = event.target.files[0];
    if (!file) return;

    setLoading(true);
    setError(null);
    try {
      const formData = new FormData();
      formData.append('file', file);

      const response = await axios.post(`${API_URL}/upload`, formData, {
        headers: {
          'Content-Type': 'multipart/form-data'
        }
      });

      setFileId(response.data.file_id);
      setAccessToken(response.data.access_token);
      setFilename(response.data.filename);
    } catch (err) {
      setError('Lỗi khi upload file: ' + (err.response?.data?.detail || err.message));
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  // Đóng editor
  const handleClose = () => {
    setFileId(null);
    setAccessToken(null);
    setFilename('');
  };

  return (
    <div className="App">
      {!fileId ? (
        <div className="container">
          <div className="header">
            <h1>🔥 Collabora Online Demo</h1>
            <p>Trình soạn thảo văn bản trực tuyến với Collabora</p>
          </div>

          <div className="actions">
            <button 
              className="btn btn-primary"
              onClick={handleCreateFile}
              disabled={loading}
            >
              {loading ? '⏳ Đang tạo...' : '📄 Tạo tài liệu mới'}
            </button>

            <div className="upload-section">
              <label className="btn btn-secondary">
                📁 Tải lên tài liệu
                <input
                  type="file"
                  accept=".doc,.docx,.xls,.xlsx,.ppt,.pptx,.odt,.ods,.odp"
                  onChange={handleFileUpload}
                  disabled={loading}
                  style={{ display: 'none' }}
                />
              </label>
              <small className="hint">
                Hỗ trợ: Word, Excel, PowerPoint, OpenDocument
              </small>
            </div>
          </div>

          {error && (
            <div className="error-message">
              ⚠️ {error}
            </div>
          )}

          <div className="info-box">
            <h3>📋 Hướng dẫn sử dụng:</h3>
            <ol>
              <li>Đảm bảo Collabora Online đang chạy tại <code>http://localhost:9980</code></li>
              <li>Khởi động FastAPI backend: <code>cd backend && uvicorn main:app --reload</code></li>
              <li>Chọn "Tạo tài liệu mới" hoặc "Tải lên tài liệu" để bắt đầu</li>
              <li>Chỉnh sửa tài liệu trực tiếp trong trình duyệt</li>
            </ol>
          </div>

          <div className="tech-stack">
            <h4>🛠️ Tech Stack:</h4>
            <div className="badges">
              <span className="badge">React</span>
              <span className="badge">FastAPI</span>
              <span className="badge">Collabora Online</span>
              <span className="badge">WOPI Protocol</span>
            </div>
          </div>
        </div>
      ) : (
        <CollaboraEditor
          fileId={fileId}
          accessToken={accessToken}
          filename={filename}
          apiUrl={API_URL}
          onClose={handleClose}
        />
      )}
    </div>
  );
}

export default App;
