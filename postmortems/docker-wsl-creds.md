# Docker WSL Credential Helper Fix
- Symptom: docker pull failed with exec format error on docker-credential-desktop.exe
- Isolate: Checked ~/.docker/config.json and saw credsStore set to desktop.exe
- Root cause: Linux Docker CLI invoked a Windows credential helper binary
- Fix: Backed up config.json and reset credsStore; verified nginx:alpine pull
