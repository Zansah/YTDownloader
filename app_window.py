#!/usr/bin/env python3
"""
YouTube Downloader - Simple Window with Working Progress
"""

import sys
import threading
import subprocess
from pathlib import Path

try:
    import PySimpleGUI as sg
    import yt_dlp
except ImportError:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "PySimpleGUI", "yt-dlp"])
    import PySimpleGUI as sg
    import yt_dlp

output_dir = Path.home() / "Downloads" / "YouTube"
output_dir.mkdir(parents=True, exist_ok=True)

def download_video(url, quality, window):
    def progress_hook(d):
        if d['status'] == 'downloading':
            percent_str = d.get('_percent_str', '0%').strip()
            speed = d.get('_speed_str', '')
            eta = d.get('_eta_str', '')
            try:
                percent = float(percent_str.replace('%', ''))
                window.write_event_value('-PROGRESS-', (percent, speed, eta))
            except:
                pass
        elif d['status'] == 'finished':
            window.write_event_value('-COMPLETE-', None)
    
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
        return True
    except Exception as e:
        return str(e)

sg.theme('DarkBlue3')

layout = [
    [sg.Text('YouTube Downloader', font=('Helvetica', 20, 'bold'), justification='center', expand_x=True)],
    [sg.Text('')],
    [sg.Text('YouTube URL:', size=(12, 1)), sg.Input(key='-URL-', expand_x=True), sg.Button('Paste', size=(8, 1))],
    [sg.Text('')],
    [sg.Text('Quality:', size=(12, 1))],
    [sg.Radio('Best Quality', 'QUALITY', default=True, key='-BEST-'), sg.Radio('1080p', 'QUALITY', key='-1080P-')],
    [sg.Radio('720p', 'QUALITY', key='-720P-'), sg.Radio('480p', 'QUALITY', key='-480P-')],
    [sg.Radio('Audio (MP3)', 'QUALITY', key='-AUDIO-')],
    [sg.Text('')],
    [sg.Button('Download', size=(20, 2), button_color=('white', '#28a745'))],
    [sg.Text('')],
    [sg.ProgressBar(100, orientation='h', size=(40, 20), key='-PROGRESS-', expand_x=True)],
    [sg.Text('', key='-STATUS-', justification='center', expand_x=True)],
    [sg.Text('', key='-SPEED-', justification='center', expand_x=True)],
    [sg.Text('')],
    [sg.Text(f'Downloads folder: {output_dir}', font=('Helvetica', 9), text_color='gray', justification='center', expand_x=True)]
]

window = sg.Window('YouTube Downloader', layout, finalize=True, element_justification='center')
downloading = False

while True:
    event, values = window.read(timeout=100)
    
    if event == sg.WIN_CLOSED:
        break
    
    if event == 'Paste':
        try:
            import pyperclip
            clipboard = pyperclip.paste()
            if clipboard and ('youtube.com' in clipboard or 'youtu.be' in clipboard):
                window['-URL-'].update(clipboard)
        except:
            # Fallback - ask user to paste manually
            pass
    
    if event == 'Download' and not downloading:
        url = values['-URL-']
        if not url:
            sg.popup_error('Please enter a YouTube URL')
            continue
        
        # Get quality
        if values['-BEST-']:
            quality = 'best'
        elif values['-1080P-']:
            quality = '1080p'
        elif values['-720P-']:
            quality = '720p'
        elif values['-480P-']:
            quality = '480p'
        else:
            quality = 'audio'
        
        downloading = True
        window['Download'].update(disabled=True, text='Downloading...')
        window['-PROGRESS-'].update(0)
        window['-STATUS-'].update('Starting download...')
        window['-SPEED-'].update('')
        
        def download_thread():
            result = download_video(url, quality, window)
            window.write_event_value('-DONE-', result)
        
        threading.Thread(target=download_thread, daemon=True).start()
    
    if event == '-PROGRESS-':
        percent, speed, eta = values[event]
        window['-PROGRESS-'].update(percent)
        window['-STATUS-'].update(f'Downloading: {percent:.1f}%')
        window['-SPEED-'].update(f'{speed}  |  ETA: {eta}')
    
    if event == '-COMPLETE-':
        window['-PROGRESS-'].update(100)
        window['-STATUS-'].update('Download complete! Processing...')
    
    if event == '-DONE-':
        downloading = False
        window['Download'].update(disabled=False, text='Download')
        
        if values[event] is True:
            window['-STATUS-'].update('Download complete!')
            window['-SPEED-'].update('')
            sg.popup_ok(f'Download completed!\n\nSaved to: {output_dir}', title='Success')
        else:
            window['-STATUS-'].update('Download failed')
            sg.popup_error(f'Download failed: {values[event]}')

window.close()
