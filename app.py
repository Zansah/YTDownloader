#!/usr/bin/env python3
"""
YouTube Downloader - Simple Working Version
Direct download - no fetch info needed
"""

import sys
import threading
import time
from pathlib import Path

try:
    import webview
    import yt_dlp
except ImportError:
    import subprocess
    subprocess.check_call([sys.executable, "-m", "pip", "install", "pywebview", "yt-dlp"])
    import webview
    import yt_dlp

output_dir = Path.home() / "Downloads" / "YouTube"
output_dir.mkdir(parents=True, exist_ok=True)

download_progress = {'percent': 0, 'status': 'idle', 'speed': '', 'eta': ''}

HTML = '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>YouTube Downloader</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif;
            background: linear-gradient(135deg, #833ab4 0%, #fd1d1d 50%, #fcb045 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px;
        }
        
        .card {
            max-width: 460px;
            width: 100%;
            background: white;
            border-radius: 28px;
            padding: 40px 32px;
            box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.3);
        }
        
        h1 {
            text-align: center;
            font-size: 28px;
            font-weight: 600;
            margin-bottom: 8px;
            background: linear-gradient(135deg, #833ab4 0%, #fd1d1d 50%, #fcb045 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }
        
        .subtitle {
            text-align: center;
            color: #8e8e8e;
            font-size: 13px;
            margin-bottom: 32px;
        }
        
        .form-group {
            margin-bottom: 20px;
        }
        
        label {
            display: block;
            font-size: 13px;
            font-weight: 600;
            color: #262626;
            margin-bottom: 8px;
        }
        
        input[type="text"] {
            width: 100%;
            padding: 14px 16px;
            font-size: 14px;
            border: 1px solid #dbdbdb;
            border-radius: 14px;
            background: #fafafa;
        }
        
        input[type="text"]:focus {
            outline: none;
            border-color: #833ab4;
            background: white;
        }
        
        .quality-grid {
            display: grid;
            grid-template-columns: repeat(2, 1fr);
            gap: 10px;
            margin-top: 8px;
        }
        
        .quality-item {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 12px 14px;
            background: #fafafa;
            border-radius: 14px;
            cursor: pointer;
            border: 1px solid #dbdbdb;
        }
        
        .quality-item.selected {
            background: rgba(131, 58, 180, 0.1);
            border-color: #833ab4;
        }
        
        .quality-item input {
            width: 16px;
            height: 16px;
            cursor: pointer;
        }
        
        .quality-item label {
            margin: 0;
            cursor: pointer;
            font-weight: normal;
            font-size: 13px;
            color: #262626;
        }
        
        button {
            width: 100%;
            padding: 14px;
            font-size: 15px;
            font-weight: 600;
            border: none;
            border-radius: 14px;
            cursor: pointer;
            margin-top: 10px;
            background: linear-gradient(135deg, #833ab4 0%, #fd1d1d 50%, #fcb045 100%);
            color: white;
            transition: transform 0.2s;
        }
        
        button:hover {
            transform: translateY(-1px);
        }
        
        button:disabled {
            opacity: 0.6;
            transform: none;
        }
        
        .progress-area {
            margin-top: 20px;
            display: none;
        }
        
        .progress-area.show {
            display: block;
        }
        
        .progress-bar {
            width: 100%;
            height: 6px;
            background: #dbdbdb;
            border-radius: 3px;
            overflow: hidden;
        }
        
        .progress-fill {
            height: 100%;
            background: linear-gradient(135deg, #833ab4 0%, #fd1d1d 50%, #fcb045 100%);
            width: 0%;
            transition: width 0.3s;
        }
        
        .progress-stats {
            display: flex;
            justify-content: space-between;
            margin-top: 12px;
            font-size: 11px;
            color: #8e8e8e;
        }
        
        .status {
            margin-top: 16px;
            padding: 12px;
            border-radius: 12px;
            text-align: center;
            font-size: 13px;
            display: none;
        }
        
        .status.success {
            background: #e8f5e9;
            color: #2e7d32;
            display: block;
        }
        
        .status.error {
            background: #ffebee;
            color: #c62828;
            display: block;
        }
        
        .folder {
            text-align: center;
            margin-top: 24px;
            padding-top: 20px;
            border-top: 1px solid #dbdbdb;
            font-size: 11px;
            color: #8e8e8e;
        }
    </style>
</head>
<body>
    <div class="card">
        <h1>YouTube Downloader</h1>
        <div class="subtitle">Paste URL and download</div>
        
        <div class="form-group">
            <label>YouTube URL</label>
            <input type="text" id="url" placeholder="https://youtube.com/watch?v=...">
        </div>
        
        <div class="form-group">
            <label>Quality</label>
            <div class="quality-grid" id="qualityGrid">
                <div class="quality-item selected" data-quality="best">
                    <input type="radio" name="quality" value="best" id="best" checked>
                    <label for="best">Best</label>
                </div>
                <div class="quality-item" data-quality="1080p">
                    <input type="radio" name="quality" value="1080p" id="q1080p">
                    <label for="q1080p">1080p</label>
                </div>
                <div class="quality-item" data-quality="720p">
                    <input type="radio" name="quality" value="720p" id="q720p">
                    <label for="q720p">720p</label>
                </div>
                <div class="quality-item" data-quality="480p">
                    <input type="radio" name="quality" value="480p" id="q480p">
                    <label for="q480p">480p</label>
                </div>
                <div class="quality-item" data-quality="audio">
                    <input type="radio" name="quality" value="audio" id="audio">
                    <label for="audio">MP3 Audio</label>
                </div>
            </div>
        </div>
        
        <button id="downloadBtn">Download</button>
        
        <div class="progress-area" id="progressArea">
            <div class="progress-bar">
                <div class="progress-fill" id="progressFill"></div>
            </div>
            <div class="progress-stats">
                <span id="progressPercent">0%</span>
                <span id="progressSpeed"></span>
                <span id="progressEta"></span>
            </div>
        </div>
        
        <div id="status" class="status"></div>
        
        <div class="folder">
            Saved to: Downloads/YouTube/
        </div>
    </div>
    
    <script>
        let progressInterval = null;
        
        document.querySelectorAll('.quality-item').forEach(item => {
            item.addEventListener('click', function() {
                document.querySelectorAll('.quality-item').forEach(i => i.classList.remove('selected'));
                this.classList.add('selected');
                const radio = this.querySelector('input');
                if (radio) radio.checked = true;
            });
        });
        
        async function startDownload() {
            const url = document.getElementById('url').value;
            if (!url) {
                showStatus('Please enter a YouTube URL', 'error');
                return;
            }
            
            const quality = document.querySelector('input[name="quality"]:checked').value;
            
            const btn = document.getElementById('downloadBtn');
            btn.disabled = true;
            btn.textContent = 'Downloading...';
            
            document.getElementById('progressArea').classList.add('show');
            document.getElementById('progressFill').style.width = '0%';
            document.getElementById('progressPercent').textContent = '0%';
            document.getElementById('progressSpeed').textContent = '';
            document.getElementById('progressEta').textContent = '';
            
            const response = await fetch('http://localhost:5000/download', {
                method: 'POST',
                headers: {'Content-Type': 'application/json'},
                body: JSON.stringify({url: url, quality: quality})
            });
            
            if (progressInterval) clearInterval(progressInterval);
            
            progressInterval = setInterval(async () => {
                try {
                    const res = await fetch('http://localhost:5000/progress');
                    const prog = await res.json();
                    
                    if (prog.percent !== undefined) {
                        const percent = Math.round(prog.percent);
                        document.getElementById('progressFill').style.width = percent + '%';
                        document.getElementById('progressPercent').textContent = percent + '%';
                        if (prog.speed) document.getElementById('progressSpeed').textContent = prog.speed;
                        if (prog.eta) document.getElementById('progressEta').textContent = 'ETA: ' + prog.eta;
                    }
                    
                    if (prog.status === 'complete') {
                        clearInterval(progressInterval);
                        document.getElementById('progressFill').style.width = '100%';
                        document.getElementById('progressPercent').textContent = '100%';
                        showStatus('Download complete!', 'success');
                        btn.disabled = false;
                        btn.textContent = 'Download';
                        setTimeout(() => {
                            document.getElementById('progressArea').classList.remove('show');
                        }, 3000);
                    } else if (prog.status === 'error') {
                        clearInterval(progressInterval);
                        showStatus('Download failed', 'error');
                        btn.disabled = false;
                        btn.textContent = 'Download';
                    }
                } catch(e) {}
            }, 500);
        }
        
        function showStatus(message, type) {
            const statusDiv = document.getElementById('status');
            statusDiv.className = 'status ' + type;
            statusDiv.innerHTML = message;
            setTimeout(() => {
                statusDiv.className = 'status';
            }, 5000);
        }
        
        document.getElementById('downloadBtn').onclick = startDownload;
        document.getElementById('url').addEventListener('keypress', function(e) {
            if (e.key === 'Enter') startDownload();
        });
    </script>
</body>
</html>
'''

class Api:
    def __init__(self):
        self.download_progress = {'percent': 0, 'status': 'idle', 'speed': '', 'eta': ''}
    
    def download_video(self, url, quality):
        self.download_progress = {'percent': 0, 'status': 'downloading', 'speed': '', 'eta': ''}
        
        def progress_hook(d):
            if d['status'] == 'downloading':
                percent_str = d.get('_percent_str', '0%').replace('%', '')
                speed = d.get('_speed_str', '')
                eta = d.get('_eta_str', '')
                try:
                    self.download_progress['percent'] = float(percent_str)
                    self.download_progress['speed'] = speed
                    self.download_progress['eta'] = eta
                except:
                    pass
            elif d['status'] == 'finished':
                self.download_progress['status'] = 'complete'
                self.download_progress['percent'] = 100
        
        ydl_opts = {
            'outtmpl': str(output_dir / '%(title)s.%(ext)s'),
            'progress_hooks': [progress_hook],
            'quiet': True,
            'no_warnings': True,
        }
        
        if quality == 'audio':
            ydl_opts['format'] = 'bestaudio/best'
            ydl_opts['postprocessors'] = [{
                'key': 'FFmpegExtractAudio',
                'preferredcodec': 'mp3',
                'preferredquality': '192',
            }]
        else:
            quality_map = {
                'best': 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
                '1080p': 'bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/best[height<=1080][ext=mp4]',
                '720p': 'bestvideo[height<=720][ext=mp4]+bestaudio[ext=m4a]/best[height<=720][ext=mp4]',
                '480p': 'bestvideo[height<=480][ext=mp4]+bestaudio[ext=m4a]/best[height<=480][ext=mp4]',
            }
            ydl_opts['format'] = quality_map.get(quality, quality_map['best'])
            ydl_opts['merge_output_format'] = 'mp4'
        
        try:
            with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                ydl.download([url])
        except Exception as e:
            self.download_progress['status'] = 'error'
            print(f"Error: {e}")
    
    def get_progress(self):
        return self.download_progress

class Server:
    def __init__(self):
        self.api = Api()
    
    def start(self):
        from flask import Flask, request, jsonify
        app = Flask(__name__)
        
        @app.route('/download', methods=['POST'])
        def download():
            data = request.get_json()
            threading.Thread(target=self.api.download_video, args=(data['url'], data['quality'])).start()
            return jsonify({'status': 'started'})
        
        @app.route('/progress')
        def progress():
            return jsonify(self.api.get_progress())
        
        app.run(host='127.0.0.1', port=5000, debug=False, use_reloader=False)

def main():
    server = Server()
    threading.Thread(target=server.start, daemon=True).start()
    
    time.sleep(1.5)
    
    webview.create_window(
        'YouTube Downloader', 
        html=HTML, 
        width=500, 
        height=620, 
        resizable=False
    )
    webview.start()

if __name__ == '__main__':
    main()
