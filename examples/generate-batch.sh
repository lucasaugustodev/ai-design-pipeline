#!/usr/bin/env bash
# Generate multiple premium images in parallel via my-image-generator
# Usage: ./generate-batch.sh ref.png

set -e
REF="${1:-ref.png}"
SERVER="${SERVER:-http://127.0.0.1:8100}"

if [ ! -f "$REF" ]; then
  echo "Reference image not found: $REF"
  echo "Usage: $0 <ref.png>"
  exit 1
fi

# Lista de prompts (edite conforme necessidade)
declare -A PROMPTS=(
  ["ball-gold-7"]="Premium 3D gold lottery ball with number 7, glossy reflective surface, warm gold tones, isolated on pure black background, photorealistic 3D render, 1024x1024. Use the built-in image_gen tool. Do not write code. Just generate and exit."
  ["ball-blue-9"]="Premium 3D royal blue lottery ball with number 9, glossy reflective surface with white highlight and gold rim, isolated on pure black background, photorealistic 3D render, 1024x1024. Use the built-in image_gen tool. Do not write code. Just generate and exit."
  ["coins-stack"]="A stack of gleaming gold coins seen from 3/4 angle, warm gold tones with soft reflections, no logos or text on coins, isolated on pure black background, photorealistic 3D render, 1024x1024. Use the built-in image_gen tool. Do not write code. Just generate and exit."
  ["logo-lion"]="A premium logo: stylized lion head with small ornate gold crown, sculpted in polished mirror-finish gold. NO background — completely transparent PNG with alpha channel. NO black rectangle. Just the lion silhouette isolated. Centered, 1024x1024. Use the built-in image_gen tool. Do not write code. Just generate and exit."
)

echo "Dispatching ${#PROMPTS[@]} parallel jobs..."
START=$(date +%s)

for name in "${!PROMPTS[@]}"; do
  prompt="${PROMPTS[$name]}"
  (
    curl -s -X POST "$SERVER/generate-with-refs" \
      -F "prompt=$prompt" \
      -F "output_name=$name" \
      -F "references=@$REF" \
      --max-time 240 \
      | grep -q '"success":true' \
      && echo "  ✓ $name" \
      || echo "  ✗ $name FAILED"
  ) &
done

wait
END=$(date +%s)
echo ""
echo "Total: $((END - START))s"
echo "Output: $SERVER/output/ (also reachable as $SERVER/images/<name>.png)"
