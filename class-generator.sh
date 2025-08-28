#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<USAGE
Usage:
  $0 ClassName [--ns path/to/namespace] [--ctor "int x, std::string s"] [--force]
Examples:
  $0 Foo
  $0 Foo --ns net/http
  $0 Foo --ns net/http --ctor "int port"
USAGE
}

PROJECT_NAME=$(basename "$(pwd)")
CLASS_NAME=""
NS_PATH=""
CTOR_PARAMS=""
FORCE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0;;
    -n|--ns)   NS_PATH="${2:-}"; shift 2;;
    -c|--ctor) CTOR_PARAMS="${2:-}"; shift 2;;
    -f|--force) FORCE=1; shift;;
    -*)
      echo "Unknown option: $1"; usage; exit 1;;
    *)
      if [[ -z "$CLASS_NAME" ]]; then CLASS_NAME="$1"; shift; else
        echo "Unexpected arg: $1"; usage; exit 1; fi
      ;;
  esac
done

[[ -n "$CLASS_NAME" ]] || { echo "ClassName required."; usage; exit 1; }

HEADER_DIR="include/$PROJECT_NAME/${NS_PATH}"
SOURCE_DIR="src/${NS_PATH}"
mkdir -p "$HEADER_DIR" "$SOURCE_DIR"

HEADER_FILE="$HEADER_DIR/$CLASS_NAME.hpp"
SOURCE_FILE="$SOURCE_DIR/$CLASS_NAME.cpp"

if [[ $FORCE -eq 0 && ( -e "$HEADER_FILE" || -e "$SOURCE_FILE" ) ]]; then
  echo "Error: target file(s) already exist:"
  [[ -e "$HEADER_FILE" ]] && echo "  $HEADER_FILE"
  [[ -e "$SOURCE_FILE" ]] && echo "  $SOURCE_FILE"
  echo "Aborting."
  exit 1
fi

# namespace forms
NS_COLONS=$(printf "%s" "$NS_PATH" | sed 's|/|::|g')
if [[ -n "$NS_COLONS" ]]; then
  FULL_NS="${PROJECT_NAME}::${NS_COLONS}"
else
  FULL_NS="${PROJECT_NAME}"
fi

# header guard: PROJ[_NS_PATH]_CLASSNAME_HPP (sanitized)
GUARD_SRC="${PROJECT_NAME}_${NS_PATH}_${CLASS_NAME}_HPP"
GUARD=$(printf "%s" "$GUARD_SRC" \
  | tr '[:lower:]' '[:upper:]' \
  | sed -E 's/[^A-Z0-9]+/_/g; s/^_+|_+$//g; s/_+/_/g')

# include path used from src (assumes compiler -Iinclude)
if [[ -n "$NS_PATH" ]]; then
  INCLUDE_PATH="${PROJECT_NAME}/${NS_PATH}/$CLASS_NAME.hpp"
else
  INCLUDE_PATH="${PROJECT_NAME}/$CLASS_NAME.hpp"
fi

# --- write header ---
cat > "$HEADER_FILE" <<EOF
#ifndef $GUARD
#define $GUARD

namespace $FULL_NS {

class $CLASS_NAME {
public:
    ~$CLASS_NAME(${CTOR_PARAMS}) = default;
};

} // namespace $FULL_NS

#endif // $GUARD
EOF

# --- write source ---
cat > "$SOURCE_FILE" <<EOF
#include "$INCLUDE_PATH"

namespace $FULL_NS {



} // namespace $FULL_NS
EOF

echo "Created:"
echo "  $HEADER_FILE"
echo "  $SOURCE_FILE"
