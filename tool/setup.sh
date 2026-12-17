#!/usr/bin/env bash
# One-time setup after cloning: generates the platform folders that aren't
# in git yet and installs the VS Code launch configs.
# Existing files (AndroidManifest, macOS entitlements, lib/, test/) are kept.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create . \
  --org com.yuvaraj \
  --project-name field_visits \
  --platforms android,ios,macos,web,windows

mkdir -p .vscode
cp tool/vscode/launch.json .vscode/launch.json

flutter pub get
echo "Done. Run: flutter run   (or pick a config in VS Code → Run and Debug)"
