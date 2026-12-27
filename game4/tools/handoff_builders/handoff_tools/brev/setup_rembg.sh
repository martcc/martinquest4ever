#!/bin/bash
# Runs ON the Brev instance. Installs rembg with GPU onnxruntime and pre-downloads models.
set -e
python3 -m pip install -q --upgrade pip
python3 -m pip install -q "rembg[gpu]" onnxruntime-gpu pillow numpy scipy
python3 - <<'EOF'
from rembg import new_session
for m in ("birefnet-general", "isnet-general-use"):
    new_session(m)
    print("model ready:", m)
import onnxruntime as ort
print("providers:", ort.get_available_providers())
EOF
nvidia-smi --query-gpu=name,memory.total --format=csv
