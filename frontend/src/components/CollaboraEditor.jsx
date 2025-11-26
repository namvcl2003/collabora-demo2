import React, { useEffect, useRef, useState } from 'react';
import axios from 'axios';
import './CollaboraEditor.css';

function CollaboraEditor({ fileId, accessToken, filename, apiUrl, onClose }) {
  const iframeRef = useRef(null);
  const [collaboraUrl, setCollaboraUrl] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    loadCollaboraUrl();
  }, [fileId, accessToken]);

  const loadCollaboraUrl = async () => {
    try {
      setLoading(true);
      setError(null);

      const response = await axios.get(`${apiUrl}/wopi/url`, {
        params: {
          file_id: fileId,
          access_token: accessToken
        }
      });

      setCollaboraUrl(response.data.collabora_url);
    } catch (err) {
      setError('Không thể tải trình soạn thảo: ' + (err.response?.data?.detail || err.message));
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const handleIframeLoad = () => {
    setLoading(false);
  };

  return (
    <div className="editor-container">
      <div className="editor-header">
        <div className="editor-info">
          <h2>📄 {filename}</h2>
          <span className="file-id">ID: {fileId}</span>
        </div>
        <button className="btn-close" onClick={onClose}>
          ✕ Đóng
        </button>
      </div>

      <div className="editor-content">
        {loading && (
          <div className="loading-overlay">
            <div className="spinner"></div>
            <p>Đang tải trình soạn thảo...</p>
          </div>
        )}

        {error && (
          <div className="error-container">
            <div className="error-icon">⚠️</div>
            <h3>Có lỗi xảy ra</h3>
            <p>{error}</p>
            <button className="btn-retry" onClick={loadCollaboraUrl}>
              🔄 Thử lại
            </button>
          </div>
        )}

        {collaboraUrl && !error && (
          <iframe
            ref={iframeRef}
            src={collaboraUrl}
            title="Collabora Online Editor"
            className="collabora-iframe"
            onLoad={handleIframeLoad}
            allow="clipboard-read; clipboard-write; fullscreen"
            sandbox="allow-same-origin allow-scripts allow-forms allow-popups allow-modals allow-downloads"
          />
        )}
      </div>

      <div className="editor-footer">
        <div className="status-bar">
          <span className="status-item">
            <span className="status-dot"></span>
            Đã kết nối
          </span>
          <span className="status-item">
            Collabora Online
          </span>
        </div>
      </div>
    </div>
  );
}

export default CollaboraEditor;
