@echo off
setlocal
set "TASK_ROOT=%~dp0..\.."
set "TASK_PYTHON=%TASK_ROOT%\.venv-gesture\Scripts\python.exe"
if not exist "%TASK_PYTHON%" (
  echo Camera environment missing. From repository root run:
  echo py -3.12 tools\setup_shift_camera.py
  pause
  exit /b 1
)
"%TASK_PYTHON%" "%~dp0lab.py" --open
pause
