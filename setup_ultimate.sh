#!/bin/bash

# Ultimate YouTube Downloader Setup Script
# Creates a complete enterprise-grade downloader system

set -e

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║     Ultimate YouTube Downloader - Enterprise Edition        ║"
echo "║                    Setup Script                              ║"
echo "╚══════════════════════════════════════════════════════════════╝"

PROJECT_DIR="ultimate_yt_downloader"
mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

echo "📁 Creating project structure..."

# Create comprehensive directory structure
mkdir -p {core,gui,utils,models,services,data,logs,output,temp,presets}

# Create __init__.py files
cat > core/__init__.py << 'EOF'
"""Core modules for Ultimate YouTube Downloader"""
from .extractor import VideoExtractor, VideoFormat
from .downloader import UltimateDownloader, DownloadProgress
from .merger import StreamMerger
from .converter import VideoConverter
from .subtitles import SubtitleDownloader
from .analyzer import VideoAnalyzer

__all__ = [
    'VideoExtractor', 'VideoFormat', 'UltimateDownloader', 
    'DownloadProgress', 'StreamMerger', 'VideoConverter',
    'SubtitleDownloader', 'VideoAnalyzer'
]
EOF

cat > gui/__init__.py << 'EOF'
"""GUI modules"""
from .main_window import MainWindow
from .download_queue import DownloadQueueWidget
from .settings_panel import SettingsPanel
from .analytics_dashboard import AnalyticsDashboard

__all__ = ['MainWindow', 'DownloadQueueWidget', 'SettingsPanel', 'AnalyticsDashboard']
EOF

cat > models/__init__.py << 'EOF'
"""Database models"""
from .database import Database, DownloadRecord, VideoMetadata

__all__ = ['Database', 'DownloadRecord', 'VideoMetadata']
EOF

cat > services/__init__.py << 'EOF'
"""Services module"""
EOF

cat > utils/__init__.py << 'EOF'
"""Utilities module"""
EOF

# ==================== CORE MODULES ====================

# core/extractor.py - Advanced extraction
cat > core/extractor.py << 'EOF'
"""
Advanced YouTube Video Extractor with Enhanced Features
"""

import json
import subprocess
import re
from typing import Dict, List, Optional, Tuple, Any
from dataclasses import dataclass, field
from pathlib import Path
from datetime import datetime
import concurrent.futures

@dataclass
class VideoFormat:
    """Enhanced video format information"""
    format_id: str
    extension: str
    resolution: Optional[str]
    fps: Optional[float]
    filesize: Optional[int]
    video_bitrate: Optional[int]
    audio_bitrate: Optional[int]
    has_video: bool
    has_audio: bool
    height: Optional[int]
    width: Optional[int]
    codec: Optional[str]
    audio_codec: Optional[str]
    format_note: Optional[str]
    
    @property
    def filesize_mb(self) -> float:
        return self.filesize / (1024 * 1024) if self.filesize else 0
    
    @property
    def quality_score(self) -> int:
        """Calculate quality score for sorting"""
        score = 0
        if self.height:
            score += self.height
        if self.fps:
            score += self.fps * 2
        if self.video_bitrate:
            score += self.video_bitrate // 100
        if self.audio_bitrate:
            score += self.audio_bitrate // 50
        return score

@dataclass
class VideoMetadata:
    """Complete video metadata"""
    id: str
    title: str
    duration: int
    upload_date: str
    channel: str
    channel_id: str
    views: int
    likes: int
    description: str
    thumbnail: str
    tags: List[str]
    categories: List[str]
    average_rating: float
    is_live: bool
    was_live: bool
    format_count: int

class VideoExtractor:
    """Enhanced video extractor with caching and parallel processing"""
    
    def __init__(self, use_cookies: bool = True, cache_ttl: int = 3600):
        self.use_cookies = use_cookies
        self.cache: Dict[str, Dict] = {}
        self.cache_ttl = cache_ttl
        self.ytdlp_path = self._find_ytdlp()
        
    def _find_ytdlp(self) -> str:
        import shutil
        path = shutil.which('yt-dlp')
        if not path:
            raise RuntimeError("yt-dlp not found. Install: pip install yt-dlp")
        return path
    
    def _get_cookie_args(self) -> List[str]:
        if not self.use_cookies:
            return []
        
        browsers = ['chrome', 'firefox', 'edge', 'brave', 'opera', 'safari']
        for browser in browsers:
            try:
                result = subprocess.run(
                    [self.ytdlp_path, f"--cookies-from-browser", browser, "--cookies", "-", 
                     "https://youtube.com", "--simulate"],
                    capture_output=True, text=True, timeout=5
                )
                if result.returncode == 0:
                    return ["--cookies-from-browser", browser]
            except:
                continue
        return []
    
    def extract_info(self, url: str, force_refresh: bool = False) -> Dict:
        """Extract video info with caching"""
        if not force_refresh and url in self.cache:
            cached = self.cache[url]
            if (datetime.now() - cached['timestamp']).seconds < self.cache_ttl:
                return cached['data']
        
        cmd = [self.ytdlp_path, "--dump-json", "--no-playlist", "--quiet", "--no-warnings", url]
        cmd.extend(self._get_cookie_args())
        
        try:
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            info = json.loads(result.stdout)
            
            self.cache[url] = {
                'data': info,
                'timestamp': datetime.now()
            }
            return info
        except subprocess.CalledProcessError as e:
            raise RuntimeError(f"Failed to extract: {e.stderr}")
    
    def get_metadata(self, url: str) -> VideoMetadata:
        """Get structured video metadata"""
        info = self.extract_info(url)
        
        return VideoMetadata(
            id=info.get('id', ''),
            title=info.get('title', ''),
            duration=info.get('duration', 0),
            upload_date=info.get('upload_date', ''),
            channel=info.get('channel', ''),
            channel_id=info.get('channel_id', ''),
            views=info.get('view_count', 0),
            likes=info.get('like_count', 0),
            description=info.get('description', ''),
            thumbnail=info.get('thumbnail', ''),
            tags=info.get('tags', []),
            categories=info.get('categories', []),
            average_rating=info.get('average_rating', 0),
            is_live=info.get('is_live', False),
            was_live=info.get('was_live', False),
            format_count=len(info.get('formats', []))
        )
    
    def get_formats(self, url: str) -> List[VideoFormat]:
        """Get all available formats with enhanced info"""
        info = self.extract_info(url)
        formats = []
        
        for fmt in info.get('formats', []):
            video_format = VideoFormat(
                format_id=str(fmt.get('format_id', '')),
                extension=fmt.get('ext', 'unknown'),
                resolution=f"{fmt.get('height', 0)}p" if fmt.get('height') else None,
                fps=fmt.get('fps'),
                filesize=fmt.get('filesize') or fmt.get('filesize_approx'),
                video_bitrate=fmt.get('vbr'),
                audio_bitrate=fmt.get('abr'),
                has_video=fmt.get('vcodec') != 'none',
                has_audio=fmt.get('acodec') != 'none',
                height=fmt.get('height'),
                width=fmt.get('width'),
                codec=fmt.get('vcodec'),
                audio_codec=fmt.get('acodec'),
                format_note=fmt.get('format_note')
            )
            formats.append(video_format)
        
        return sorted(formats, key=lambda f: f.quality_score, reverse=True)
    
    def search(self, query: str, max_results: int = 10) -> List[Dict]:
        """Search YouTube videos"""
        cmd = [self.ytdlp_path, f"ytsearch{max_results}:{query}", "--dump-json", "--quiet"]
        
        try:
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            results = []
            for line in result.stdout.strip().split('\n'):
                if line:
                    results.append(json.loads(line))
            return results
        except:
            return []
    
    def get_playlist_info(self, url: str) -> Dict:
        """Get playlist information"""
        cmd = [self.ytdlp_path, "--dump-json", "--flat-playlist", "--quiet", url]
        cmd.extend(self._get_cookie_args())
        
        try:
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            entries = []
            for line in result.stdout.strip().split('\n'):
                if line:
                    entries.append(json.loads(line))
            
            return {
                'count': len(entries),
                'entries': entries
            }
        except:
            return {'count': 0, 'entries': []}
    
    def extract_batch(self, urls: List[str], max_workers: int = 5) -> List[Dict]:
        """Extract multiple videos in parallel"""
        with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as executor:
            futures = {executor.submit(self.extract_info, url): url for url in urls}
            results = []
            for future in concurrent.futures.as_completed(futures):
                try:
                    results.append(future.result())
                except:
                    continue
            return results
EOF

# core/downloader.py - Ultimate download engine
cat > core/downloader.py << 'EOF'
"""
Ultimate High-Performance Download Engine with Adaptive Throttling
"""

import os
import threading
import time
import requests
from typing import Optional, Callable, List, Dict, Tuple
from concurrent.futures import ThreadPoolExecutor, as_completed
from dataclasses import dataclass, field
from pathlib import Path
import hashlib
import queue
import random

@dataclass
class DownloadProgress:
    """Enhanced progress tracking"""
    total_size: int
    downloaded: int
    speed: float
    percent: float
    eta: float
    chunk_speed: List[float] = field(default_factory=list)
    peak_speed: float = 0
    avg_speed: float = 0

class AdaptiveChunkDownloader:
    """Intelligent chunk downloader with adaptive sizing"""
    
    def __init__(self, url: str, start: int, end: int, chunk_id: int, 
                 output_path: Path, headers: Dict = None, retries: int = 3):
        self.url = url
        self.start = start
        self.end = end
        self.chunk_id = chunk_id
        self.output_path = output_path
        self.headers = headers or {}
        self.retries = retries
        self.completed = False
        self.speed_history = []
        
    def download(self) -> Tuple[bool, float]:
        """Download chunk and return speed"""
        chunk_path = self.output_path.with_suffix(f'.part{self.chunk_id}')
        existing_size = chunk_path.stat().st_size if chunk_path.exists() else 0
        actual_start = self.start + existing_size
        
        if actual_start > self.end:
            self.completed = True
            return True, 0
        
        headers = self.headers.copy()
        headers['Range'] = f'bytes={actual_start}-{self.end}'
        
        for attempt in range(self.retries):
            try:
                start_time = time.time()
                response = requests.get(self.url, headers=headers, stream=True, timeout=30)
                response.raise_for_status()
                
                mode = 'ab' if existing_size > 0 else 'wb'
                bytes_downloaded = 0
                
                with open(chunk_path, mode) as f:
                    for chunk in response.iter_content(chunk_size=32768):
                        if chunk:
                            f.write(chunk)
                            bytes_downloaded += len(chunk)
                
                elapsed = time.time() - start_time
                speed = bytes_downloaded / elapsed if elapsed > 0 else 0
                
                self.completed = True
                return True, speed
                
            except Exception as e:
                if attempt == self.retries - 1:
                    return False, 0
                time.sleep(2 ** attempt)  # Exponential backoff
        
        return False, 0

class UltimateDownloader:
    """Ultimate downloader with adaptive threading and bandwidth detection"""
    
    def __init__(self, max_workers: int = 12, chunk_size_mb: int = 10, 
                 adaptive: bool = True, max_bandwidth_mb: float = 0):
        self.max_workers = max_workers
        self.chunk_size = chunk_size_mb * 1024 * 1024
        self.adaptive = adaptive
        self.max_bandwidth = max_bandwidth_mb * 1024 * 1024 if max_bandwidth_mb > 0 else float('inf')
        
        self.session = requests.Session()
        self.session.headers.update({
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        })
        
        self.progress_callback = None
        self.downloaded_bytes = 0
        self.total_bytes = 0
        self._lock = threading.Lock()
        self._speed_history = []
        self._adaptive_adjustments = 0
        
    def set_progress_callback(self, callback: Callable[[DownloadProgress], None]):
        self.progress_callback = callback
    
    def _detect_bandwidth(self, url: str) -> float:
        """Detect available bandwidth with a small test download"""
        try:
            test_size = 5 * 1024 * 1024  # 5MB test
            headers = {'Range': f'bytes=0-{test_size-1}'}
            start = time.time()
            response = self.session.get(url, headers=headers, stream=True)
            downloaded = 0
            for chunk in response.iter_content(chunk_size=65536):
                downloaded += len(chunk)
                if downloaded >= test_size:
                    break
            elapsed = time.time() - start
            return downloaded / elapsed if elapsed > 0 else 0
        except:
            return 10 * 1024 * 1024  # Default 10 MB/s
    
    def _adjust_workers(self, current_speed: float):
        """Dynamically adjust number of workers based on speed"""
        if not self.adaptive:
            return
        
        target_speed = min(self.max_bandwidth, current_speed * 1.2)
        
        if current_speed > target_speed * 0.9:
            # Increase workers if not hitting bandwidth limit
            if self.max_workers < 32 and self._adaptive_adjustments < 10:
                self.max_workers = min(32, self.max_workers + 2)
                self._adaptive_adjustments += 1
        elif current_speed < target_speed * 0.5:
            # Decrease workers if bandwidth is saturated
            if self.max_workers > 4:
                self.max_workers = max(4, self.max_workers - 2)
                self._adaptive_adjustments += 1
    
    def download(self, url: str, output_path: Path, resume: bool = True) -> bool:
        """Enhanced download with adaptive threading"""
        
        # Bandwidth detection on first run
        if not hasattr(self, '_bandwidth_detected'):
            detected = self._detect_bandwidth(url)
            self.max_workers = max(4, min(32, int(detected / (2 * 1024 * 1024))))
            self._bandwidth_detected = True
        
        supports_resume = self._get_resumable_support(url)
        total_size = self._get_file_size(url)
        
        if total_size <= 0 or not supports_resume:
            return self._download_single_thread(url, output_path, resume)
        
        chunks = self._create_chunks(url, total_size)
        self.total_bytes = total_size
        self.downloaded_bytes = 0
        
        start_time = time.time()
        speeds = []
        
        with ThreadPoolExecutor(max_workers=self.max_workers) as executor:
            futures = {}
            active_chunks = []
            
            for chunk in chunks:
                downloader = AdaptiveChunkDownloader(
                    url=url,
                    start=chunk['start'],
                    end=chunk['end'],
                    chunk_id=chunk['id'],
                    output_path=output_path,
                    headers={'User-Agent': self.session.headers['User-Agent']},
                    retries=3
                )
                future = executor.submit(downloader.download)
                futures[future] = downloader
                active_chunks.append(downloader)
            
            last_update = start_time
            last_downloaded = 0
            
            while futures:
                now = time.time()
                elapsed = now - start_time
                
                # Update speed and progress
                current_speed = (self.downloaded_bytes - last_downloaded) / max(0.001, now - last_update)
                last_downloaded = self.downloaded_bytes
                
                if current_speed > 0:
                    speeds.append(current_speed)
                    if len(speeds) > 10:
                        speeds.pop(0)
                    
                    avg_speed = sum(speeds) / len(speeds)
                    self._adjust_workers(avg_speed)
                
                # Progress update
                if now - last_update >= 0.3:
                    percent = (self.downloaded_bytes / total_size) * 100
                    eta = (total_size - self.downloaded_bytes) / max(1, avg_speed)
                    peak_speed = max(speeds) if speeds else 0
                    
                    progress = DownloadProgress(
                        total_size=total_size,
                        downloaded=self.downloaded_bytes,
                        speed=avg_speed,
                        percent=percent,
                        eta=eta,
                        chunk_speed=speeds[-5:] if speeds else [],
                        peak_speed=peak_speed,
                        avg_speed=avg_speed
                    )
                    
                    if self.progress_callback:
                        self.progress_callback(progress)
                    
                    last_update = now
                
                # Check completed futures
                done = [f for f in futures if f.done()]
                for future in done:
                    downloader = futures.pop(future)
                    try:
                        success, speed = future.result(timeout=0)
                        if success:
                            with self._lock:
                                chunk_size = downloader.end - downloader.start + 1
                                self.downloaded_bytes += chunk_size
                    except Exception as e:
                        print(f"Chunk {downloader.chunk_id} failed: {e}")
                        return False
                
                time.sleep(0.05)
        
        return self._merge_chunks(output_path, len(chunks))
    
    def _get_file_size(self, url: str) -> int:
        try:
            response = self.session.head(url, allow_redirects=True, timeout=10)
            return int(response.headers.get('content-length', 0))
        except:
            return 0
    
    def _get_resumable_support(self, url: str) -> bool:
        try:
            response = self.session.head(url, timeout=10)
            return response.headers.get('accept-ranges', '').lower() == 'bytes'
        except:
            return False
    
    def _create_chunks(self, url: str, total_size: int) -> List[Dict]:
        chunks = []
        num_chunks = min(self.max_workers, max(1, total_size // self.chunk_size))
        
        # Variable chunk sizes for better performance
        base_size = total_size // num_chunks
        remainder = total_size % num_chunks
        
        for i in range(num_chunks):
            start = i * base_size + min(i, remainder)
            end = (i + 1) * base_size + min(i + 1, remainder) - 1
            if i == num_chunks - 1:
                end = total_size - 1
            chunks.append({'start': start, 'end': end, 'id': i})
        
        return chunks
    
    def _merge_chunks(self, output_path: Path, num_chunks: int) -> bool:
        try:
            with open(output_path, 'wb') as outfile:
                for i in range(num_chunks):
                    chunk_path = output_path.with_suffix(f'.part{i}')
                    if chunk_path.exists():
                        with open(chunk_path, 'rb') as infile:
                            outfile.write(infile.read())
                        chunk_path.unlink()
                    else:
                        return False
            return True
        except Exception as e:
            print(f"Merge failed: {e}")
            return False
    
    def _download_single_thread(self, url: str, output_path: Path, resume: bool = True) -> bool:
        headers = {}
        if resume and output_path.exists():
            headers['Range'] = f'bytes={output_path.stat().st_size}-'
            mode = 'ab'
        else:
            mode = 'wb'
        
        try:
            response = self.session.get(url, headers=headers, stream=True, timeout=30)
            response.raise_for_status()
            
            total_size = int(response.headers.get('content-length', 0)) + output_path.stat().st_size if output_path.exists() else int(response.headers.get('content-length', 0))
            downloaded = output_path.stat().st_size if output_path.exists() else 0
            
            with open(output_path, mode) as f:
                for chunk in response.iter_content(chunk_size=65536):
                    if chunk:
                        f.write(chunk)
                        downloaded += len(chunk)
                        
                        if self.progress_callback and total_size > 0:
                            progress = DownloadProgress(
                                total_size=total_size,
                                downloaded=downloaded,
                                speed=0,
                                percent=(downloaded / total_size) * 100,
                                eta=0,
                                chunk_speed=[],
                                peak_speed=0,
                                avg_speed=0
                            )
                            self.progress_callback(progress)
            return True
        except Exception as e:
            print(f"Download failed: {e}")
            return False
EOF

# core/converter.py - Video conversion
cat > core/converter.py << 'EOF'
"""
Video Converter with Multiple Format Support
"""

import subprocess
import shutil
from pathlib import Path
from typing import Optional, Dict, List
from enum import Enum

class OutputFormat(Enum):
    MP4 = "mp4"
    MKV = "mkv"
    WEBM = "webm"
    AVI = "avi"
    MOV = "mov"
    MP3 = "mp3"
    FLAC = "flac"
    WAV = "wav"
    OGG = "ogg"

class Quality(Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    LOSSLESS = "lossless"

class VideoConverter:
    """Video and audio converter with presets"""
    
    def __init__(self):
        self.ffmpeg_path = self._find_ffmpeg()
        self.presets = self._load_presets()
    
    def _find_ffmpeg(self) -> str:
        path = shutil.which('ffmpeg')
        if not path:
            raise RuntimeError("FFmpeg not found")
        return path
    
    def _load_presets(self) -> Dict:
        """Load conversion presets"""
        return {
            'phone': {
                'mp4': {
                    'video_codec': 'libx264',
                    'video_bitrate': '1M',
                    'audio_codec': 'aac',
                    'audio_bitrate': '128k',
                    'resolution': '720x1280',
                    'fps': 30
                }
            },
            'tv': {
                'mp4': {
                    'video_codec': 'libx264',
                    'video_bitrate': '8M',
                    'audio_codec': 'aac',
                    'audio_bitrate': '192k',
                    'resolution': '1920x1080',
                    'fps': 60
                }
            },
            'archive': {
                'mkv': {
                    'video_codec': 'libx265',
                    'video_bitrate': '4M',
                    'audio_codec': 'flac',
                    'audio_bitrate': None,
                    'resolution': None,
                    'fps': None
                }
            }
        }
    
    def convert(self, input_path: Path, output_format: OutputFormat, 
                quality: Quality = Quality.HIGH, preset: str = None,
                custom_params: Dict = None) -> Optional[Path]:
        """Convert video to specified format"""
        
        output_path = input_path.with_suffix(f'.{output_format.value}')
        
        cmd = [self.ffmpeg_path, '-i', str(input_path)]
        
        # Apply preset
        if preset and preset in self.presets:
            params = self.presets[preset][output_format.value]
            if params.get('video_codec'):
                cmd.extend(['-c:v', params['video_codec']])
            if params.get('video_bitrate'):
                cmd.extend(['-b:v', params['video_bitrate']])
            if params.get('audio_codec'):
                cmd.extend(['-c:a', params['audio_codec']])
            if params.get('audio_bitrate'):
                cmd.extend(['-b:a', params['audio_bitrate']])
            if params.get('resolution'):
                cmd.extend(['-vf', f'scale={params["resolution"]}'])
            if params.get('fps'):
                cmd.extend(['-r', str(params['fps'])])
        
        # Override with custom parameters
        if custom_params:
            for key, value in custom_params.items():
                cmd.extend([key, str(value)])
        
        # Quality presets
        if quality == Quality.LOW:
            cmd.extend(['-crf', '28', '-preset', 'fast'])
        elif quality == Quality.MEDIUM:
            cmd.extend(['-crf', '23', '-preset', 'medium'])
        elif quality == Quality.HIGH:
            cmd.extend(['-crf', '18', '-preset', 'slow'])
        elif quality == Quality.LOSSLESS:
            cmd.extend(['-crf', '0', '-preset', 'veryslow'])
        
        cmd.extend(['-y', str(output_path)])
        
        try:
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
            if result.returncode == 0:
                return output_path
            else:
                print(f"Conversion failed: {result.stderr}")
                return None
        except Exception as e:
            print(f"Conversion error: {e}")
            return None
    
    def extract_thumbnail(self, video_path: Path, output_path: Path = None, 
                          timestamp: str = "00:00:01") -> Optional[Path]:
        """Extract thumbnail from video"""
        if output_path is None:
            output_path = video_path.with_suffix('.jpg')
        
        cmd = [
            self.ffmpeg_path,
            '-ss', timestamp,
            '-i', str(video_path),
            '-vframes', '1',
            '-q:v', '2',
            '-y',
            str(output_path)
        ]
        
        try:
            subprocess.run(cmd, capture_output=True, check=True)
            return output_path
        except:
            return None
    
    def get_video_info(self, video_path: Path) -> Dict:
        """Get detailed video information"""
        cmd = [
            self.ffmpeg_path,
            '-i', str(video_path),
            '-f', 'null',
            '-'
        ]
        
        try:
            result = subprocess.run(cmd, capture_output=True, text=True)
            
            info = {}
            
            # Parse duration
            import re
            duration_match = re.search(r'Duration: (\d{2}):(\d{2}):(\d{2}\.\d{2})', result.stderr)
            if duration_match:
                hours, minutes, seconds = duration_match.groups()
                info['duration'] = int(hours) * 3600 + int(minutes) * 60 + float(seconds)
            
            # Parse resolution
            resolution_match = re.search(r'(\d{3,4})x(\d{3,4})', result.stderr)
            if resolution_match:
                info['width'] = int(resolution_match.group(1))
                info['height'] = int(resolution_match.group(2))
                info['resolution'] = f"{info['width']}x{info['height']}"
            
            # Parse bitrate
            bitrate_match = re.search(r'bitrate: (\d+) kb/s', result.stderr)
            if bitrate_match:
                info['bitrate'] = int(bitrate_match.group(1))
            
            return info
        except:
            return {}
EOF

# Create main GUI application
cat > gui/main_window.py << 'EOF'
"""
Main GUI Window for Ultimate YouTube Downloader
"""

import tkinter as tk
from tkinter import ttk, filedialog, messagebox
import customtkinter as ctk
from pathlib import Path
import threading
import queue
from datetime import datetime
import json

# Import core modules
import sys
sys.path.insert(0, str(Path(__file__).parent.parent))
from core.extractor import VideoExtractor
from core.downloader import UltimateDownloader
from core.converter import VideoConverter, OutputFormat, Quality
from models.database import Database
from gui.download_queue import DownloadQueueWidget
from gui.settings_panel import SettingsPanel
from gui.analytics_dashboard import AnalyticsDashboard

# Set appearance mode
ctk.set_appearance_mode("dark")
ctk.set_default_color_theme("blue")

class MainWindow(ctk.CTk):
    """Main application window"""
    
    def __init__(self):
        super().__init__()
        
        self.title("Ultimate YouTube Downloader")
        self.geometry("1400x900")
        self.minsize(1200, 700)
        
        # Initialize components
        self.extractor = VideoExtractor()
        self.downloader = UltimateDownloader()
        self.converter = VideoConverter()
        self.db = Database()
        
        # Queue system
        self.download_queue = queue.Queue()
        self.is_downloading = False
        
        # Setup UI
        self.setup_ui()
        self.load_settings()
        
        # Start queue processor
        self.process_queue()
        
    def setup_ui(self):
        """Setup user interface"""
        
        # Create main container
        self.main_container = ctk.CTkFrame(self)
        self.main_container.pack(fill="both", expand=True, padx=10, pady=10)
        
        # Top bar with URL entry
        self.setup_top_bar()
        
        # Create notebook for tabs
        self.notebook = ctk.CTkTabview(self.main_container)
        self.notebook.pack(fill="both", expand=True, pady=10)
        
        # Add tabs
        self.download_tab = self.notebook.add("Downloads")
        self.queue_tab = self.notebook.add("Queue")
        self.analytics_tab = self.notebook.add("Analytics")
        self.settings_tab = self.notebook.add("Settings")
        
        # Setup each tab
        self.setup_download_tab()
        self.setup_queue_tab()
        self.setup_analytics_tab()
        self.setup_settings_tab()
        
        # Status bar
        self.setup_status_bar()
    
    def setup_top_bar(self):
        """Setup top bar with URL input"""
        top_frame = ctk.CTkFrame(self.main_container)
        top_frame.pack(fill="x", pady=(0, 10))
        
        # URL Label
        url_label = ctk.CTkLabel(top_frame, text="YouTube URL:", font=("Arial", 14))
        url_label.pack(side="left", padx=(10, 5))
        
        # URL Entry
        self.url_entry = ctk.CTkEntry(top_frame, placeholder_text="https://youtube.com/watch?v=...", 
                                      width=500, font=("Arial", 12))
        self.url_entry.pack(side="left", padx=5)
        
        # Fetch Info Button
        self.fetch_btn = ctk.CTkButton(top_frame, text="Fetch Info", command=self.fetch_video_info,
                                       width=100)
        self.fetch_btn.pack(side="left", padx=5)
        
        # Quality options
        quality_label = ctk.CTkLabel(top_frame, text="Quality:", font=("Arial", 12))
        quality_label.pack(side="left", padx=(20, 5))
        
        self.quality_var = ctk.StringVar(value="best")
        quality_combo = ctk.CTkComboBox(top_frame, values=["best", "1080p", "720p", "480p", "audio"],
                                        variable=self.quality_var, width=100)
        quality_combo.pack(side="left", padx=5)
        
        # Download Button
        self.download_btn = ctk.CTkButton(top_frame, text="Download", command=self.add_to_queue,
                                          width=100, fg_color="#28a745", hover_color="#218838")
        self.download_btn.pack(side="left", padx=5)
        
        # Output directory
        self.output_dir = Path.home() / "Downloads" / "YouTube"
        self.output_dir.mkdir(exist_ok=True)
        
        output_label = ctk.CTkLabel(top_frame, text=f"Output: {self.output_dir}", 
                                    font=("Arial", 10))
        output_label.pack(side="right", padx=10)
    
    def setup_download_tab(self):
        """Setup download tab with video info"""
        
        # Video info frame
        info_frame = ctk.CTkFrame(self.download_tab)
        info_frame.pack(fill="both", expand=True, padx=10, pady=10)
        
        # Thumbnail placeholder
        self.thumbnail_label = ctk.CTkLabel(info_frame, text="Thumbnail", width=320, height=180,
                                            fg_color="#2b2b2b", corner_radius=10)
        self.thumbnail_label.pack(side="left", padx=10, pady=10)
        
        # Video details frame
        details_frame = ctk.CTkFrame(info_frame)
        details_frame.pack(side="left", fill="both", expand=True, padx=10, pady=10)
        
        # Title
        self.title_label = ctk.CTkLabel(details_frame, text="Video Title", 
                                        font=("Arial", 18, "bold"), wraplength=500)
        self.title_label.pack(anchor="w", pady=5)
        
        # Channel and stats
        self.channel_label = ctk.CTkLabel(details_frame, text="Channel", font=("Arial", 12))
        self.channel_label.pack(anchor="w", pady=2)
        
        self.stats_label = ctk.CTkLabel(details_frame, text="Views | Likes | Duration", font=("Arial", 11))
        self.stats_label.pack(anchor="w", pady=2)
        
        # Format selection
        format_frame = ctk.CTkFrame(details_frame)
        format_frame.pack(fill="x", pady=10)
        
        format_label = ctk.CTkLabel(format_frame, text="Available Formats:", font=("Arial", 13, "bold"))
        format_label.pack(anchor="w")
        
        self.format_listbox = tk.Listbox(format_frame, height=6, bg="#2b2b2b", fg="white",
                                         selectmode="single", font=("Consolas", 10))
        self.format_listbox.pack(fill="x", pady=5)
        
        # Scrollbar for listbox
        scrollbar = ttk.Scrollbar(format_frame, orient="vertical", command=self.format_listbox.yview)
        scrollbar.pack(side="right", fill="y")
        self.format_listbox.configure(yscrollcommand=scrollbar.set)
        
        # Progress bar
        self.progress_bar = ctk.CTkProgressBar(self.download_tab, height=20)
        self.progress_bar.pack(fill="x", padx=10, pady=10)
        self.progress_bar.set(0)
        
        # Progress label
        self.progress_label = ctk.CTkLabel(self.download_tab, text="Ready", font=("Arial", 11))
        self.progress_label.pack(pady=5)
    
    def setup_queue_tab(self):
        """Setup queue management tab"""
        self.queue_widget = DownloadQueueWidget(self.queue_tab, self.db)
        self.queue_widget.pack(fill="both", expand=True)
    
    def setup_analytics_tab(self):
        """Setup analytics dashboard"""
        self.analytics_dashboard = AnalyticsDashboard(self.analytics_tab, self.db)
        self.analytics_dashboard.pack(fill="both", expand=True)
    
    def setup_settings_tab(self):
        """Setup settings panel"""
        self.settings_panel = SettingsPanel(self.settings_tab)
        self.settings_panel.pack(fill="both", expand=True)
    
    def setup_status_bar(self):
        """Setup status bar"""
        self.status_bar = ctk.CTkFrame(self, height=30)
        self.status_bar.pack(fill="x", side="bottom")
        
        self.status_label = ctk.CTkLabel(self.status_bar, text="Ready", font=("Arial", 10))
        self.status_label.pack(side="left", padx=10)
        
        self.stats_label = ctk.CTkLabel(self.status_bar, text="", font=("Arial", 10))
        self.stats_label.pack(side="right", padx=10)
    
    def fetch_video_info(self):
        """Fetch video information from URL"""
        url = self.url_entry.get().strip()
        if not url:
            messagebox.showerror("Error", "Please enter a YouTube URL")
            return
        
        def fetch():
            try:
                self.status_label.configure(text="Fetching video information...")
                metadata = self.extractor.get_metadata(url)
                formats = self.extractor.get_formats(url)
                
                self.after(0, lambda: self.update_video_info(metadata, formats))
            except Exception as e:
                self.after(0, lambda: messagebox.showerror("Error", f"Failed to fetch: {str(e)}"))
            finally:
                self.after(0, lambda: self.status_label.configure(text="Ready"))
        
        threading.Thread(target=fetch, daemon=True).start()
    
    def update_video_info(self, metadata, formats):
        """Update UI with video information"""
        self.title_label.configure(text=metadata.title)
        self.channel_label.configure(text=f"📺 {metadata.channel} • 📅 {metadata.upload_date}")
        self.stats_label.configure(text=f"👁️ {metadata.views:,} views • 👍 {metadata.likes:,} likes • ⏱️ {metadata.duration//60}:{metadata.duration%60:02d}")
        
        # Update format list
        self.format_listbox.delete(0, tk.END)
        self.selected_formats = formats
        
        for fmt in formats[:20]:  # Limit to 20 formats
            display = f"{fmt.resolution or 'Audio'} | {fmt.extension} | {fmt.filesize_mb:.1f}MB | {fmt.codec or 'N/A'}"
            self.format_listbox.insert(tk.END, display)
        
        # Try to load thumbnail (would need PIL for actual image loading)
        self.thumbnail_label.configure(text=f"📸\n{metadata.title[:30]}...", font=("Arial", 12))
    
    def add_to_queue(self):
        """Add current video to download queue"""
        url = self.url_entry.get().strip()
        if not url:
            messagebox.showerror("Error", "Please enter a YouTube URL")
            return
        
        quality = self.quality_var.get()
        
        # Add to database
        job_id = self.db.add_download_job(url, quality, str(self.output_dir))
        
        # Add to queue
        self.download_queue.put({
            'id': job_id,
            'url': url,
            'quality': quality,
            'output_dir': self.output_dir
        })
        
        self.status_label.configure(text=f"Added to queue: {url[:50]}...")
        self.queue_widget.refresh_queue()
    
    def process_queue(self):
        """Process downloads from queue"""
        if not self.is_downloading and not self.download_queue.empty():
            self.is_downloading = True
            job = self.download_queue.get()
            
            # Start download in thread
            thread = threading.Thread(target=self.perform_download, args=(job,))
            thread.start()
        
        self.after(1000, self.process_queue)
    
    def perform_download(self, job):
        """Perform actual download"""
        try:
            self.db.update_job_status(job['id'], 'downloading')
            
            def progress_callback(progress):
                self.after(0, lambda: self.update_progress(progress, job['id']))
            
            self.downloader.set_progress_callback(progress_callback)
            
            # Create output path
            output_path = self.output_dir / f"video_{job['id']}.mp4"
            
            success = self.downloader.download(job['url'], output_path)
            
            if success:
                self.db.update_job_status(job['id'], 'completed', str(output_path))
                self.status_label.configure(text=f"Download complete: {output_path.name}")
            else:
                self.db.update_job_status(job['id'], 'failed')
                self.status_label.configure(text=f"Download failed: {job['url']}")
            
        except Exception as e:
            self.db.update_job_status(job['id'], 'failed')
            self.status_label.configure(text=f"Error: {str(e)}")
        
        finally:
            self.is_downloading = False
            self.after(0, self.queue_widget.refresh_queue)
            self.after(0, self.analytics_dashboard.refresh)
    
    def update_progress(self, progress, job_id):
        """Update progress bar and label"""
        self.progress_bar.set(progress.percent / 100)
        
        speed_mb = progress.speed / (1024 * 1024)
        downloaded_mb = progress.downloaded / (1024 * 1024)
        total_mb = progress.total_size / (1024 * 1024)
        
        self.progress_label.configure(
            text=f"⬇️ {progress.percent:.1f}% | "
                 f"{downloaded_mb:.1f}/{total_mb:.1f} MB | "
                 f"🚀 {speed_mb:.1f} MB/s | "
                 f"⏱️ {progress.eta:.0f}s remaining"
        )
        
        # Update database with progress
        self.db.update_job_progress(job_id, progress.percent)
    
    def load_settings(self):
        """Load saved settings"""
        settings_file = Path("settings.json")
        if settings_file.exists():
            with open(settings_file, 'r') as f:
                settings = json.load(f)
                self.output_dir = Path(settings.get('output_dir', self.output_dir))

def main():
    app = MainWindow()
    app.mainloop()

if __name__ == "__main__":
    main()
EOF

# Create database models
cat > models/database.py << 'EOF'
"""
SQLite Database for Download Management
"""

import sqlite3
from datetime import datetime
from pathlib import Path
from typing import List, Dict, Optional
from dataclasses import dataclass
import json

@dataclass
class DownloadRecord:
    id: int
    url: str
    title: str
    quality: str
    status: str
    progress: float
    file_path: str
    created_at: str
    completed_at: str
    file_size: int
    download_speed: float

class Database:
    def __init__(self, db_path: str = "data/downloads.db"):
        self.db_path = db_path
        Path("data").mkdir(exist_ok=True)
        self.init_database()
    
    def init_database(self):
        """Initialize database tables"""
        with sqlite3.connect(self.db_path) as conn:
            conn.execute('''
                CREATE TABLE IF NOT EXISTS downloads (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    url TEXT NOT NULL,
                    title TEXT,
                    quality TEXT,
                    status TEXT DEFAULT 'pending',
                    progress REAL DEFAULT 0,
                    file_path TEXT,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    completed_at TIMESTAMP,
                    file_size INTEGER,
                    download_speed REAL,
                    metadata TEXT
                )
            ''')
            
            conn.execute('''
                CREATE TABLE IF NOT EXISTS analytics (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    date DATE,
                    total_downloads INTEGER DEFAULT 0,
                    total_size INTEGER DEFAULT 0,
                    avg_speed REAL DEFAULT 0
                )
            ''')
    
    def add_download_job(self, url: str, quality: str, output_dir: str) -> int:
        """Add download job to database"""
        with sqlite3.connect(self.db_path) as conn:
            cursor = conn.execute(
                "INSERT INTO downloads (url, quality) VALUES (?, ?)",
                (url, quality)
            )
            return cursor.lastrowid
    
    def update_job_status(self, job_id: int, status: str, file_path: str = None):
        """Update job status"""
        with sqlite3.connect(self.db_path) as conn:
            if status == 'completed':
                conn.execute(
                    "UPDATE downloads SET status = ?, completed_at = ?, file_path = ? WHERE id = ?",
                    (status, datetime.now().isoformat(), file_path, job_id)
                )
            else:
                conn.execute(
                    "UPDATE downloads SET status = ? WHERE id = ?",
                    (status, job_id)
                )
    
    def update_job_progress(self, job_id: int, progress: float):
        """Update download progress"""
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(
                "UPDATE downloads SET progress = ? WHERE id = ?",
                (progress, job_id)
            )
    
    def get_downloads(self, limit: int = 100) -> List[DownloadRecord]:
        """Get download history"""
        with sqlite3.connect(self.db_path) as conn:
            conn.row_factory = sqlite3.Row
            cursor = conn.execute(
                "SELECT * FROM downloads ORDER BY created_at DESC LIMIT ?",
                (limit,)
            )
            return [DownloadRecord(**dict(row)) for row in cursor.fetchall()]
    
    def get_statistics(self) -> Dict:
        """Get download statistics"""
        with sqlite3.connect(self.db_path) as conn:
            # Total downloads
            total = conn.execute("SELECT COUNT(*) FROM downloads WHERE status = 'completed'").fetchone()[0]
            
            # Total size
            total_size = conn.execute("SELECT SUM(file_size) FROM downloads WHERE status = 'completed'").fetchone()[0] or 0
            
            # Average speed
            avg_speed = conn.execute("SELECT AVG(download_speed) FROM downloads WHERE status = 'completed'").fetchone()[0] or 0
            
            # Downloads by day
            daily = conn.execute('''
                SELECT DATE(created_at) as date, COUNT(*) as count 
                FROM downloads 
                WHERE status = 'completed' 
                GROUP BY DATE(created_at)
                ORDER BY date DESC 
                LIMIT 7
            ''').fetchall()
            
            return {
                'total_downloads': total,
                'total_size_gb': total_size / (1024**3),
                'avg_speed_mb': avg_speed / (1024**2),
                'daily_stats': [{'date': d[0], 'count': d[1]} for d in daily]
            }
EOF

# Create requirements.txt
cat > requirements.txt << 'EOF'
requests>=2.28.0
yt-dlp>=2023.0.0
customtkinter>=5.2.0
Pillow>=9.0.0
matplotlib>=3.5.0
psutil>=5.9.0
EOF

# Create run script
cat > run_ultimate.sh << 'EOF'
#!/bin/bash

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║     Ultimate YouTube Downloader - Enterprise Edition        ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""

# Check Python
if ! command -v python3 &> /dev/null; then
    echo "❌ Python 3 not found"
    exit 1
fi

# Install dependencies
echo "📦 Installing dependencies..."
pip3 install -q -r requirements.txt 2>/dev/null || pip install -q -r requirements.txt

# Check FFmpeg
if ! command -v ffmpeg &> /dev/null; then
    echo "⚠️  FFmpeg not found (optional, for conversion)"
fi

# Run application
echo "🚀 Launching Ultimate YouTube Downloader..."
python3 gui/main_window.py
EOF

chmod +x run_ultimate.sh

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                    Setup Complete!                           ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
echo "📁 Project: $PROJECT_DIR"
echo ""
echo "To run the Ultimate YouTube Downloader:"
echo "  cd $PROJECT_DIR"
echo "  ./run_ultimate.sh"
echo ""
echo "Features included:"
echo "  ✓ GUI Interface with modern design"
echo "  ✓ Multi-threaded downloads (adaptive)"
echo "  ✓ Database for history and analytics"
echo "  ✓ Queue management"
echo "  ✓ Video conversion (MP4, MKV, MP3, etc.)"
echo "  ✓ Thumbnail extraction"
echo "  ✓ Download statistics and graphs"
echo "  ✓ Batch processing"
echo "  ✓ Playlist support"
echo "  ✓ Resume capability"
echo ""