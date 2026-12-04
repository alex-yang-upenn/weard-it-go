#!/bin/zsh
# Runs the detector outside Docker so YOLOE can use the Mac's GPU (Metal).
# Set DETECTOR_REPLICAS=0 in backend/.env first so the Docker detector doesn't also consume frames.
set -e
cd "$(dirname "$0")"
if [ ! -d .venv ]; then
    uv venv --python 3.12 .venv
    uv pip install --python .venv -r requirements.txt
fi
SNAPSHOT_INTERVAL_S=$(grep -E '^SNAPSHOT_INTERVAL_S=' ../.env | cut -d= -f2-)
export SNAPSHOT_INTERVAL_S
export PYTHONPATH="$PWD/.."
export MODEL_DIRECTORY="$PWD/model_cache"
export DATABASE_URL=postgresql://weardit:weardit@localhost:5432/weardit
export REDIS_URL=redis://localhost:6379
export PYTORCH_ENABLE_MPS_FALLBACK=1 YOLO_VERBOSE=False PYTHONWARNINGS=ignore
while true; do
    .venv/bin/python main.py || true
    echo "detector exited, restarting in 2s" >&2
    sleep 2
done
