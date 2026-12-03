#!/bin/zsh
set -e
TASK_DIR="${0:A:h}"
TASK_ROOT="${TASK_DIR:h:h}"
TASK_PYTHON="$TASK_ROOT/.venv-gesture/bin/python"
if [[ ! -x "$TASK_PYTHON" ]]; then
  echo 'Camera environment missing. From the repository root run:'
  echo 'python3.12 tools/setup_shift_camera.py'
  read -r 'reply?Press Enter to close.'
  exit 1
fi
exec "$TASK_PYTHON" "$TASK_DIR/lab.py" --open
