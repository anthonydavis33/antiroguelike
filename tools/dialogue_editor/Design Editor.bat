@echo off
rem Double-click to start the Design Editor (dialogue, characters, items, timeline). Close this window to stop it.
cd /d "%~dp0"
python dialogue_editor.py
if errorlevel 1 pause
