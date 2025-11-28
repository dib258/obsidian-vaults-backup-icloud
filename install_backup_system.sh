#!/bin/bash

###############################################################################
# Obsidian Backup System - Installation Script (Improved)
###############################################################################

set -e  # Exit on any error

echo "=========================================="
echo "Obsidian Backup System - Installation"
echo "=========================================="
echo ""

# Check if running on macOS
if [ "$(uname)" != "Darwin" ]; then
    echo "ERROR: This script is for macOS only"
    exit 1
fi

# Check if backup script exists in current directory
if [ ! -f "obsidian_backup.sh" ]; then
    echo "ERROR: obsidian_backup.sh not found in current directory"
    echo "Please run this script from the directory containing the backup files"
    exit 1
fi

# Extract configuration from the script to display accurate info
echo "📋 Reading configuration from obsidian_backup.sh..."
BACKUP_DIR=$(grep '^BACKUP_DIR=' obsidian_backup.sh | head -1 | cut -d'"' -f2)
SOURCE_DIR=$(grep '^SOURCE_DIR=' obsidian_backup.sh | head -1 | cut -d'"' -f2)
MAX_BACKUPS=$(grep '^MAX_BACKUPS=' obsidian_backup.sh | grep -v '^#' | head -1 | cut -d'=' -f2 | tr -d ' ')

echo ""
echo "Configuration detected:"
echo "  Source:      $SOURCE_DIR"
echo "  Backup to:   $BACKUP_DIR"
echo "  Keep backups: $MAX_BACKUPS"
echo ""

# Confirm before proceeding
read -p "Does this look correct? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Installation cancelled. Please edit obsidian_backup.sh first."
    exit 1
fi

# Create .obsidian directory if it doesn't exist
mkdir -p ~/.obsidian

# Install backup script
echo ""
echo "1. Installing backup script..."
cp obsidian_backup.sh ~/.obsidian/
chmod +x ~/.obsidian/obsidian_backup.sh
echo "   ✓ Installed to ~/.obsidian/obsidian_backup.sh"

# Install launchd plist
echo ""
echo "2. Installing launchd configuration..."
if [ -f "com.obsidian.backup.plist" ]; then
    cp com.obsidian.backup.plist ~/Library/LaunchAgents/
    echo "   ✓ Installed to ~/Library/LaunchAgents/com.obsidian.backup.plist"
else
    echo "   ⚠️  com.obsidian.backup.plist not found, skipping"
fi

# Load the launchd job
echo ""
echo "3. Loading launchd job..."
launchctl unload ~/Library/LaunchAgents/com.obsidian.backup.plist 2>/dev/null || true
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist
echo "   ✓ Backup job loaded and activated"

# Test the backup immediately
echo ""
echo "4. Running initial backup test..."
~/.obsidian/obsidian_backup.sh

# Verify backup was created
EXPANDED_BACKUP_DIR=$(eval echo "$BACKUP_DIR")
if [ -d "$EXPANDED_BACKUP_DIR" ]; then
    BACKUP_COUNT=$(ls -d "$EXPANDED_BACKUP_DIR"/backup_* 2>/dev/null | wc -l | tr -d ' ')
    if [ "$BACKUP_COUNT" -gt 0 ]; then
        echo "   ✓ Initial backup completed ($BACKUP_COUNT backup(s) found)"

        # Show actual backup location
        LATEST_BACKUP=$(ls -td "$EXPANDED_BACKUP_DIR"/backup_* 2>/dev/null | head -1)
        BACKUP_SIZE=$(du -sh "$LATEST_BACKUP" 2>/dev/null | cut -f1)
        echo "   ✓ Latest backup: $(basename "$LATEST_BACKUP") ($BACKUP_SIZE)"
    else
        echo "   ⚠️  No backups found yet"
    fi
else
    echo "   ⚠️  Backup directory not found: $EXPANDED_BACKUP_DIR"
fi

# Extract schedule from plist
if [ -f ~/Library/LaunchAgents/com.obsidian.backup.plist ]; then
    INTERVAL=$(grep -A1 "StartInterval" ~/Library/LaunchAgents/com.obsidian.backup.plist | grep "integer" | sed 's/[^0-9]//g')
    if [ -n "$INTERVAL" ]; then
        HOURS=$((INTERVAL / 3600))
        SCHEDULE_INFO="Every $HOURS hour(s)"
    else
        SCHEDULE_INFO="Custom schedule"
    fi
fi

# Show status
echo ""
echo "=========================================="
echo "Installation complete!"
echo "=========================================="
echo ""
echo "Configuration:"
echo "  Backup schedule:  ${SCHEDULE_INFO:-Every 2 hours}"
echo "  Backup location:  $BACKUP_DIR"
echo "  Max backups kept: $MAX_BACKUPS"
echo "  Log file:         ~/.obsidian/backup.log"
echo ""
echo "Useful commands:"
echo "  Manual backup:      ~/.obsidian/obsidian_backup.sh"
echo "  View logs:          tail -f ~/.obsidian/backup.log"
echo "  Check status:       launchctl list | grep obsidian"
echo "  Verify config:      ./verify_backup_config.sh"
echo "  Open backups:       open '$EXPANDED_BACKUP_DIR'"
echo ""
echo "  Unload job:         launchctl unload ~/Library/LaunchAgents/com.obsidian.backup.plist"
echo "  Reload job:         launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist"
echo ""
echo "Next automatic backup will run in ${HOURS:-2} hour(s)."
echo "=========================================="
