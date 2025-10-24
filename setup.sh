#!/usr/bin/env bash
# setup.sh - idempotent setup for Ubuntu/Debian. Installs system deps, python venv, clones repo (if given), installs python deps, and can run the app.
# Usage:
#   ./setup.sh            # setup in current directory (assumes app files present)
#   ./setup.sh /path/to/clone git@github.com:username/repo.git  # clone and setup

set -euo pipefail
IFS=$'\n\t'

echo "----- setup.sh started -----"

# === CONFIG ===
REPO_TO_CLONE="${2:-}"       # optional second argument: SSH repo URL to clone
CLONE_DIR="${1:-}"           # optional first arg: target dir to clone into
PYTHON_MIN=3                 # require python3
VENV_DIR="venv"
REQUIREMENTS="requirements.txt"

# Helper: run cmd and show it
run() { echo -e "\n▶️  $*"; "$@"; }

# Check sudo available (not strictly necessary if user can run apt)
if ! command -v sudo >/dev/null 2>&1; then
  echo "Please install sudo or run this script as root."
  exit 1
fi

# 1) apt update + install system packages if not present
echo "Checking system packages..."
run sudo apt-get update -y

# install python3, python3-venv, pip, git - skip if already installed
PKGS=()
command -v python3 >/dev/null 2>&1 || PKGS+=("python3")
command -v pip3 >/dev/null 2>&1 || PKGS+=("python3-pip")
python3 -c "import venv" >/dev/null 2>&1 || PKGS+=("python3-venv")
command -v git >/dev/null 2>&1 || PKGS+=("git")
if [ ${#PKGS[@]} -ne 0 ]; then
  echo "Installing: ${PKGS[*]}"
  run sudo apt-get install -y "${PKGS[@]}"
else
  echo "All required system packages already installed."
fi

# 2) If REPO_TO_CLONE provided, clone it (idempotent)
if [ -n "$REPO_TO_CLONE" ]; then
  if [ -z "$CLONE_DIR" ]; then
    echo "When providing a repository to clone, pass target dir as first arg."
    exit 1
  fi
  if [ -d "$CLONE_DIR" ]; then
    echo "Directory $CLONE_DIR already exists. Skipping clone."
  else
    echo "Cloning $REPO_TO_CLONE -> $CLONE_DIR"
    run git clone "$REPO_TO_CLONE" "$CLONE_DIR"
  fi
  cd "$CLONE_DIR"
fi

# 3) Ensure we're in a directory with requirements.txt or warn
if [ ! -f "$REQUIREMENTS" ]; then
  echo "Warning: $REQUIREMENTS not found in $(pwd). If you only wanted system setup, it's OK."
else
  echo "Found $REQUIREMENTS"
fi

# 4) Create or reuse Python venv
if [ -d "$VENV_DIR" ]; then
  echo "Using existing venv at ./$VENV_DIR"
else
  echo "Creating venv at ./$VENV_DIR"
  run python3 -m venv "$VENV_DIR"
fi

# 5) Activate venv and install requirements
# Use the same shell for activation so subsequent commands run in same terminal
echo "Activating venv and installing Python packages..."
# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"
if [ -f "$REQUIREMENTS" ]; then
  run pip install --upgrade pip
  run pip install -r "$REQUIREMENTS"
else
  echo "No requirements.txt found; skipping pip install."
fi

# 6) Helpful notes for running
echo
echo "✅ Setup complete."
echo "To run locally in this terminal (already activated):"
echo "   python app.py"
echo "Or run with gunicorn (recommended for production-like start):"
echo "   gunicorn app:app --bind 0.0.0.0:\${PORT:-5000} --workers 3"
echo
echo "If you ran clone mode, cd'd into the directory for you. The virtualenv is at ./$VENV_DIR."
echo "To reactivate venv in a new terminal: run 'source $VENV_DIR/bin/activate' then the commands above."
echo "----- setup.sh finished -----"
