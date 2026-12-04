#!/bin/zsh
# Runs the embedder outside Docker so it can use the Mac's GPU (Metal).
# Set EMBEDDER_REPLICAS=0 and EMBEDDER_URL=http://host.docker.internal:8001 in backend/.env first.
set -e
cd "$(dirname "$0")"
if [ ! -d .venv ]; then
    uv venv --python 3.12 .venv
    uv pip install --python .venv -r requirements.txt
    mkdir -p .venv/qwen_reference
    curl -sL -o .venv/qwen_reference/qwen3_vl_embedding.py \
        https://raw.githubusercontent.com/QwenLM/Qwen3-VL-Embedding/393e2978d27852b0d0230d6994f37f9c15bed73c/src/models/qwen3_vl_embedding.py
fi
export PYTHONPATH="$PWD/.venv/qwen_reference:$PWD/.."
export HF_HOME="$PWD/model_cache"
export DATABASE_URL=postgresql://weardit:weardit@localhost:5432/weardit
export REDIS_URL=redis://localhost:6379
export TRANSFORMERS_VERBOSITY=error HF_HUB_DISABLE_PROGRESS_BARS=1 PYTHONWARNINGS=ignore
while true; do
    .venv/bin/uvicorn main:create_app --factory --host 0.0.0.0 --port 8001 --log-level warning || true
    echo "embedder exited, restarting in 2s" >&2
    sleep 2
done
