# immich-workflow

Windows batch workflow for importing camera SD card dumps into Immich using `immich-go.exe`. It uploads photos and videos from a local staging folder and automatically stacks RAW + JPEG pairs in a single pass with the **JPEG as the cover image**.

## Prerequisites

1. **Windows** (uses `Import_to_immich.bat`).
2. **`immich-go.exe`** (tested on `v0.32.0`) placed in the same directory as `Import_to_immich.bat`.
3. **API Key configuration:**
   - Copy `immich.properties.example` to `immich.properties`.
   - Set your Immich API key in `immich.properties`:
     ```properties
     API_KEY=your_immich_api_key_here
     ```
   - `immich.properties` is listed in `.gitignore` so your secret is not committed.
4. **Immich server access:** Ensure `IMMICH_URL` in `Import_to_immich.bat` points to your reachable Immich instance (currently `http://10.0.40.2:8080`).
5. **Staging folder:** Ensure `C:\Users\siddh\Pictures\Camera Dump` exists.

## Workflow

### 1. Copy files from your SD card
- **Copy** (rather than move) your photos and videos from the camera SD card (e.g., `DCIM\...`) into:
  ```text
  C:\Users\siddh\Pictures\Camera Dump
  ```
- Subfolders are supported—`immich-go` scans the folder recursively.
- Keep matching RAW + JPEG pairs (for example, `DSC00410.ARW` and `DSC00410.JPG`) together so `immich-go` can pair and stack them.
- Leave the files on your SD card until you have verified the import in Immich.

### 2. Run the import script
- Double-click `Import_to_immich.bat`, or run it from a terminal:
  ```powershell
  .\Import_to_immich.bat
  ```
- The script checks that `immich.properties`, `API_KEY`, `immich-go.exe`, and `Camera Dump` exist and are non-empty, then runs `immich-go.exe upload from-folder` with `--manage-raw-jpeg=StackCoverJPG`.
- Wait for the `immich-go` TUI to finish and print:
  ```text
  All done! Verify in Immich before clearing "C:\Users\siddh\Pictures\Camera Dump".
  ```
- If any errors occur, the script prints the exit code and pauses so you can inspect the output before clearing anything.

## Post-Run Steps

After `Import_to_immich.bat` finishes, follow this checklist before deleting anything:

1. **Check the script result**
   - Confirm the window ends with `All done!` and no errors.
   - If it reports `Upload finished with errors`, do **not** clear `Camera Dump` or the SD card yet—check `immich-go.log` in the script directory, fix the issue (e.g., network/server unreachable), and re-run the script (already-uploaded files will be skipped as duplicates).
2. **Verify in Immich**
   - Open your Immich web UI (`http://10.0.40.2:8080`).
   - Confirm the expected number of new photos and videos appear in your timeline.
   - Open a few RAW + JPEG shots and verify they are **stacked** with the **JPEG as the cover image** (and the RAW file nested inside the stack).
   - Check **Administration → Jobs** if thumbnails, metadata extraction, or smart search are still running.
3. **Clear the staging folder**
   - Once verified in Immich, delete the contents of `C:\Users\siddh\Pictures\Camera Dump` (keep the empty `Camera Dump` folder itself).
   - **Why this matters:** Even when files are already on the server, `immich-go` still scans `Camera Dump` and re-runs metadata/stacking checks on any coupled RAW + JPEG pairs left in it. Clearing it keeps future runs fast.
4. **Format / clear your SD card (optional)**
   - Only after confirming everything is safely in Immich (and any external backup you keep), clear the SD card—ideally by formatting it **in your camera** rather than deleting files from Windows.

## Configuration & Tips

- **Changing settings:** Edit the `CONFIGURATION` block in `Import_to_immich.bat` to adjust `IMMICH_URL`, `TARGET_FOLDER`, or `CONCURRENT_TASKS` (default `2`).
- **Testing without uploading:** Temporarily add `--dry-run` to the `immich-go.exe` command in `Import_to_immich.bat` to preview what would be uploaded, skipped, or stacked.
- **Optional `immich-go` flags:** See the comments at the top of `Import_to_immich.bat` for examples like `--into-album`, `--folder-as-album=FOLDER`, `--tag`, `--manage-burst=Stack`, and `--date-range`.
