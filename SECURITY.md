# Security & Privacy Rules

1. **Path Privacy & Portability**
   - No personal or hardcoded filesystem paths are stored in tracked repository files.
   - `launch.bat` auto-detects Steam's Portal 2 installation or prompts the user for their own folder, storing it only in the gitignored `local_portal2_path.txt`.

2. **Safe & Verifiable Binaries (`.dll`)**
   - When `bin/` is empty (as in v0.1), the mod runs exclusively on Valve's official, signed Steam `client.dll` and `server.dll`.
   - Any future custom-compiled `.dll` builds will be compiled from public/auditable source with no network calls or telemetry, and accompanied by a `SHA256SUMS.txt` manifest so users can verify hashes (`Get-FileHash`) or build from source themselves.

3. **Minimal Setup**
   - The only external requirement is a legitimate Steam installation of Portal 2 for game assets.
