#!/bin/bash

###############################################################################
# Obsidian Backup Configuration Checker
###############################################################################

echo "=========================================="
echo "Backup Configuration Verification"
echo "=========================================="
echo ""

# Check if backup script exists
if [ ! -f ~/.obsidian/obsidian_backup.sh ]; then
    echo "❌ Backup script not found at ~/.obsidian/obsidian_backup.sh"
    exit 1
fi

echo "✓ Backup script found"
echo ""

# Extract BACKUP_DIR from the actual installed script
echo "📁 Checking actual backup directory configured in script..."
CONFIGURED_BACKUP_DIR=$(grep '^BACKUP_DIR=' ~/.obsidian/obsidian_backup.sh | head -1 | cut -d'"' -f2)

if [ -z "$CONFIGURED_BACKUP_DIR" ]; then
    echo "❌ Could not extract BACKUP_DIR from script"
    exit 1
fi

echo "   Configured backup location:"
echo "   $CONFIGURED_BACKUP_DIR"
echo ""

# Expand the path for checking
EXPANDED_PATH=$(eval echo "$CONFIGURED_BACKUP_DIR")
echo "   Expanded path:"
echo "   $EXPANDED_PATH"
echo ""

# Check if directory exists
if [ -d "$EXPANDED_PATH" ]; then
    echo "✓ Backup directory exists"

    # Check for backups
    BACKUP_COUNT=$(ls -d "$EXPANDED_PATH"/backup_* 2>/dev/null | wc -l | tr -d ' ')
    echo "   Found $BACKUP_COUNT backup(s)"

    if [ "$BACKUP_COUNT" -gt 0 ]; then
        echo ""
        echo "📦 Recent backups:"
        ls -lht "$EXPANDED_PATH" | grep "^d" | grep "backup_" | head -5
    fi
else
    echo "⚠️  Backup directory does NOT exist yet"
    echo "   It will be created on first backup"
fi

echo ""
echo "=========================================="
echo "Other Configuration Details"
echo "=========================================="
echo ""

# Check SOURCE_DIR
SOURCE_DIR=$(grep '^SOURCE_DIR=' ~/.obsidian/obsidian_backup.sh | head -1 | cut -d'"' -f2)
echo "Source directory: $SOURCE_DIR"

# Check MAX_BACKUPS
MAX_BACKUPS=$(grep '^MAX_BACKUPS=' ~/.obsidian/obsidian_backup.sh | grep -v '^#' | head -1 | cut -d'=' -f2 | tr -d ' ')
echo "Max backups kept: $MAX_BACKUPS"

# Check log file location
LOG_FILE=$(grep '^LOG_FILE=' ~/.obsidian/obsidian_backup.sh | head -1 | cut -d'"' -f2)
echo "Log file: $LOG_FILE"

echo ""
echo "=========================================="
echo "Schedule Configuration"
echo "=========================================="
echo ""

if [ -f ~/Library/LaunchAgents/com.obsidian.backup.plist ]; then
    echo "✓ LaunchAgent configuration found"

    # Check if it's loaded
    if launchctl list | grep -q "com.obsidian.backup"; then
        echo "✓ Backup job is running"
    else
        echo "⚠️  Backup job is NOT running"
        echo "   Run: launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist"
    fi

    # Extract interval
    INTERVAL=$(grep -A1 "StartInterval" ~/Library/LaunchAgents/com.obsidian.backup.plist | grep "integer" | sed 's/[^0-9]//g')
    if [ -n "$INTERVAL" ]; then
        HOURS=$((INTERVAL / 3600))
        echo "   Backup frequency: Every $HOURS hour(s)"
    fi
else
    echo "❌ LaunchAgent configuration NOT found"
fi

echo ""
echo "=========================================="
echo "Recommendations"
echo "=========================================="
echo ""

# Check if path looks correct
if echo "$CONFIGURED_BACKUP_DIR" | grep -q "com~apple~CloudDocs"; then
    echo "✓ Path looks correct (using com~apple~CloudDocs)"
elif echo "$CONFIGURED_BACKUP_DIR" | grep -q "iCloud~md~obsidian"; then
    echo "⚠️  Path is using iCloud~md~obsidian"
    echo "   You may want to update this to com~apple~CloudDocs"
fi

echo ""
echo "To test backup manually:"
echo "  ~/.obsidian/obsidian_backup.sh"
echo ""
echo "To view logs:"
echo "  tail -f ~/.obsidian/backup.log"
echo ""
echo "=========================================="
