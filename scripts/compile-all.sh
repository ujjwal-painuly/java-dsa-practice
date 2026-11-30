#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_ROOT="$(mktemp -d)"
trap 'rm -rf "$BUILD_ROOT"' EXIT

compiled=0
while IFS= read -r -d '' source_file; do
  relative_path="${source_file#"$ROOT_DIR/"}"
  # Only inspect column-zero declarations so nested public classes are not mistaken for the file's main type.
  declaration="$(grep -E '^(public[[:space:]]+(abstract[[:space:]]+|final[[:space:]]+)?|abstract[[:space:]]+|final[[:space:]]+)?(class|interface|enum|record)[[:space:]]+[A-Za-z_$][A-Za-z0-9_$]*' "$source_file" | head -n 1 || true)"
  if [[ -n "$declaration" ]]; then
    class_name="$(printf '%s\n' "$declaration" | sed -E 's/^(public[[:space:]]+)?(abstract[[:space:]]+|final[[:space:]]+)?(class|interface|enum|record)[[:space:]]+([A-Za-z_$][A-Za-z0-9_$]*).*/\4/')"
  else
    class_name="$(basename "$source_file" .java)"
  fi

  target_dir="$BUILD_ROOT/$compiled"
  mkdir -p "$target_dir/out"
  cp "$source_file" "$target_dir/$class_name.java"
  echo "Compiling $relative_path as $class_name.java"
  javac -encoding UTF-8 -d "$target_dir/out" "$target_dir/$class_name.java"
  compiled=$((compiled + 1))
done < <(find "$ROOT_DIR" -type d \( -name .git -o -name tests \) -prune -o -type f -name '*.java' -print0)

if [[ "$compiled" -eq 0 ]]; then
  echo "No Java source files were found."
  exit 1
fi

echo "Successfully compiled $compiled standalone Java source files."
