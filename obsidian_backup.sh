#!/bin/bash

###############################################################################
# Obsidian Vault Backup Script
#
# Purpose: Safely backup Obsidian vaults to iCloud Drive
# Method: Time-based with change detection (runs via launchd)
#
# Why NOT fswatch:
# - Too trigger-happy (fires on every tiny change)
# - Can cause sync conflicts if backing up while editing
# - More complex to manage and debug
# - Higher resource usage
#
# Why scheduled backups:
# - Runs at set intervals (e.g., every 2 hours)
# - Only backs up if changes detected (smart!)
# - More predictable and debuggable
# - Less resource intensive
# - Still very safe (max 2 hours of data loss)
###############################################################################

# Configuration
SOURCE_DIR="$HOME/Obsidian"
BACKUP_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Backups/Obsidian_Backups"
LOG_FILE="$HOME/.obsidian/backup.log"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
MAX_BACKUPS=10  # Keep last 10 backups (adjust as needed)

# Create directories if they don't exist
mkdir -p "$BACKUP_DIR"
mkdir -p "$HOME/.obsidian"

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Error handling
error_exit() {
    log "ERROR: $1"
    exit 1
}

# Check if source directory exists
if [ ! -d "$SOURCE_DIR" ]; then
    error_exit "Source directory does not exist: $SOURCE_DIR"
fi

# Check if anything changed since last backup
# Uses modification times of all files (except workspace and cache)
CHECKSUM_FILE="$HOME/.obsidian/last_backup_checksum"
CURRENT_CHECKSUM=$(find "$SOURCE_DIR" -type f \
    -not -path "*/\.obsidian/workspace*.json" \
    -not -path "*/\.obsidian/Cache/*" \
    -not -path "*/.trash/*" \
    -not -path "*/.DS_Store" \
    -exec stat -f "%m %N" {} \; 2>/dev/null | md5)

if [ -f "$CHECKSUM_FILE" ]; then
    LAST_CHECKSUM=$(cat "$CHECKSUM_FILE")
    if [ "$CURRENT_CHECKSUM" = "$LAST_CHECKSUM" ]; then
        log "No changes detected since last backup. Skipping."
        exit 0
    fi
fi

log "=========================================="
log "Changes detected. Starting backup..."

# Count files to backup
FILE_COUNT=$(find "$SOURCE_DIR" -type f -not -path "*/\.DS_Store" | wc -l | tr -d ' ')
log "Source: $SOURCE_DIR ($FILE_COUNT files)"

# Create timestamped backup directory
BACKUP_TARGET="$BACKUP_DIR/backup_$TIMESTAMP"
mkdir -p "$BACKUP_TARGET" || error_exit "Failed to create backup directory"

# Perform backup with rsync
# Key flags:
# -a : archive mode (preserves permissions, timestamps, etc)
# -v : verbose (logged)
# --delete : remove files from backup that were deleted from source
# --exclude : skip device-specific and temporary files

log "Running rsync to: $BACKUP_TARGET"

rsync -av \
    --exclude=".DS_Store" \
    --exclude="*/\.obsidian/workspace.json" \
    --exclude="*/\.obsidian/workspace-mobile.json" \
    --exclude="*/\.obsidian/Cache/" \
    --exclude="*/\.trash/" \
    --exclude="*/\.obsidian/plugins/*/data.json.bak" \
    --delete \
    "$SOURCE_DIR/" \
    "$BACKUP_TARGET/" >> "$LOG_FILE" 2>&1

# Check if rsync succeeded
if [ ${PIPESTATUS[0]} -eq 0 ]; then
    log "✓ Backup completed successfully"

    # Save checksum for next run
    echo "$CURRENT_CHECKSUM" > "$CHECKSUM_FILE"

    # Verify backup
    BACKUP_FILE_COUNT=$(find "$BACKUP_TARGET" -type f | wc -l | tr -d ' ')
    log "✓ Verified: $BACKUP_FILE_COUNT files in backup"

    # Cleanup old backups (keep last MAX_BACKUPS)
    log "Cleaning up old backups (keeping last $MAX_BACKUPS)..."
    cd "$BACKUP_DIR" || exit
    BACKUP_COUNT=$(ls -t | grep "^backup_" | wc -l | tr -d ' ')

    if [ "$BACKUP_COUNT" -gt "$MAX_BACKUPS" ]; then
        ls -t | grep "^backup_" | tail -n +$((MAX_BACKUPS + 1)) | while read old_backup; do
            log "  Removing old backup: $old_backup"
            rm -rf "$old_backup"
        done
    fi

    # Create a "latest" symlink for easy access
    cd "$BACKUP_DIR" || exit
    rm -f latest
    ln -s "backup_$TIMESTAMP" latest

    log "✓ Backup complete. Location: $BACKUP_DIR/latest"
    log "=========================================="
else
    error_exit "Rsync failed with exit code: ${PIPESTATUS[0]}"
fi

exit 0
