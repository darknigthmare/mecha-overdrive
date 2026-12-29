@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=godot"
"%GODOT%" --headless --path godot --import
if errorlevel 1 exit /b 1
"%GODOT%" --path godot --rendering-method forward_plus --rendering-driver vulkan
