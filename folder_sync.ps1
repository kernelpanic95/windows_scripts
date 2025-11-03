# === sync-folders.ps1 ===
# Safely replace a folder with a fresh copy from the main server.
# Moves the old folder to a temporary location first.
# Logs every action to a file.

# === CONFIGURATION ===
$source      = "\\Main-SERVER1\test_folder"   # Folder on the main server
$destination = "C:\test_dest_folder"           # Folder on the backup machine
$tempFolder  = "C:\test_temp_folder"          # Temporary folder for the old version
$logFile     = "C:\Users\UTENTE\Desktop\sync_log.txt"      # Log file path

# === FUNCTIONS ===
function Log($message) {
    $timestamp = (Get-Date).ToString("dddd dd/MM/yyyy HH:mm")
    "$timestamp - $message" | Out-File -FilePath $logFile -Append
    Write-Host $message
}
# Function to copy files with progress bar
function Copy-WithProgress($sourcePath, $destPath) {
    $files = Get-ChildItem -Path $sourcePath -Recurse -File
    $total = $files.Count
    $i = 0

    foreach ($file in $files) {
        $i++
        $relativePath = $file.FullName.Substring($sourcePath.Length)
        $targetFile = Join-Path $destPath $relativePath
        $targetDir = Split-Path $targetFile

        if (-not (Test-Path $targetDir)) {
            New-Item -ItemType Directory -Path $targetDir | Out-Null
        }

        Copy-Item -Path $file.FullName -Destination $targetFile -Force

        $percent = [math]::Round(($i / $total) * 100, 2)
        Write-Progress -Activity "Copying files..." -Status "$percent% complete ($i of $total)" -PercentComplete $percent
    }

    Write-Progress -Activity "Copying files..." -Completed
}

# === START ===
$startTime = Get-Date
Log "`n=== Starting folder sync at $startTime ==="

# 1. Check if source exists
if (-Not (Test-Path $source)) {
    Log "ERROR: Source folder not found: $source"
    exit 1
}

# 2. Move old destination to temp folder
if (Test-Path $destination) {
    if (Test-Path $tempFolder) {
        Log "Removing old temporary folder..."
        Remove-Item -Path $tempFolder -Recurse -Force
    }
    Log "Moving existing destination folder to temporary location..."
    Move-Item -Path $destination -Destination $tempFolder
}

# 3. Copy new data from source (with progress bar)
try {
    Log "Copying new folder from source..."
    Copy-WithProgress -sourcePath $source -destPath $destination
    Log "Copy completed successfully."

    # 4. Delete the old version (only if copy succeeded)
    if (Test-Path $tempFolder) {
        Log "Removing old version..."
        Remove-Item -Path $tempFolder -Recurse -Force
        Log "Old version removed."
    }

    Log "=== Folder sync finished successfully ==="
}
catch {
    $errorMsg = "ERROR: Sync failed — $($_.Exception.Message)"
    Log $errorMsg

    if (Test-Path $tempFolder) {
        Log "Restoring old version..."
        Move-Item -Path $tempFolder -Destination $destination -Force
        Log "Old version restored."
    }

    Log "=== Sync aborted due to error ==="
    exit 1
}
