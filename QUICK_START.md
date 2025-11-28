# Obsidian Backup System - Quick Start

## TL;DR

Replaces your old `fswatch` script with a better automated backup system that:
- Runs every 2 hours (instead of on every file change)
- Only backs up when files actually changed (smart!)
- Keeps last 10 backups with auto-cleanup
- Backs up to iCloud (accessible on all devices)
- Full logging for troubleshooting

## Installation (3 minutes)

```bash
# 1. Download the files to your Mac

# 2. Navigate to download location
cd ~/Downloads

# 3. Make installer executable
chmod +x install_backup_system.sh

# 4. Run it
./install_backup_system.sh

# Done! Your backups are now running automatically.
```

## Files You Received

1. **obsidian_backup.sh** - The backup script (does the actual work)
2. **com.obsidian.backup.plist** - Schedule configuration (tells Mac when to run)
3. **install_backup_system.sh** - Installer (sets everything up)
4. **Obsidian_Backup_System_Guide.md** - Complete documentation

## What Happens After Installation

- Backups run every 2 hours automatically
- Location: `~/Library/Mobile Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/`
- Logs: `~/.obsidian/backup.log`
- No action needed from you!

## Useful Commands

```bash
# Manual backup (run now)
~/.obsidian/obsidian_backup.sh

# View logs
tail -f ~/.obsidian/backup.log

# Check if running
launchctl list | grep obsidian

# Open backup folder
open ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
```

## Why This Is Better Than fswatch

Your old script:
```bash
fswatch -o /Users/dib258/Obsidian/vaults | while read; do
  rsync -av --delete /Users/dib258/Obsidian/vaults /Users/dib258/Library/Mobile\ Documents/iCloud~md~obsidian/Documents
done
```

Problems:
- ⚠️ Fires on **every single file change** (dozens per minute while editing)
- ⚠️ Can cause sync conflicts with iCloud
- ⚠️ Resource intensive (constant monitoring)
- ⚠️ No versioning (overwrites same location)
- ⚠️ No logging

New system:
- ✓ Runs every 2 hours (configurable)
- ✓ Only backs up if changes detected
- ✓ Keeps multiple versions with timestamps
- ✓ Auto-cleanup (configurable retention)
- ✓ Complete logging
- ✓ No performance impact
- ✓ Much more reliable

## Quick Verification

After installation, verify it's working:

```bash
# Check job is loaded
launchctl list | grep obsidian
# Should output: 0	0	com.obsidian.backup

# Check log
tail ~/.obsidian/backup.log
# Should show successful backup

# Check backups exist
ls ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
# Should show backup_TIMESTAMP folders
```

## Common Customizations

### Run More/Less Frequently

Edit `~/Library/LaunchAgents/com.obsidian.backup.plist`:

```xml
<!-- Every 1 hour = 3600 -->
<!-- Every 2 hours = 7200 (default) -->
<!-- Every 4 hours = 14400 -->
<!-- Every 6 hours = 21600 -->
<key>StartInterval</key>
<integer>7200</integer>
```

Then reload:
```bash
launchctl unload ~/Library/LaunchAgents/com.obsidian.backup.plist
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist
```

### Keep More/Fewer Backups

Edit `~/.obsidian/obsidian_backup.sh`:

```bash
MAX_BACKUPS=10  # Change this number
```

## Restore a File

```bash
# Option 1: Use Finder
open ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/

# Option 2: Command line
cp ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/mymind/path/to/file.md \
   ~/Obsidian/mymind/path/to/
```

## Troubleshooting

If something doesn't work:

```bash
# Test manual backup
~/.obsidian/obsidian_backup.sh

# Check for errors
cat ~/.obsidian/backup_stderr.log

# View full log
less ~/.obsidian/backup.log
```

## Read the Full Guide

For complete documentation, see: **Obsidian_Backup_System_Guide.md**

It covers:
- Detailed configuration options
- Restore procedures
- Advanced usage
- FAQ
- Maintenance tips
- Integration with LiveSync

---

## Bottom Line

You now have:
- ✓ Automated, reliable backups
- ✓ No performance impact
- ✓ Version history (last 10 backups)
- ✓ iCloud storage (free, accessible anywhere)
- ✓ Complete logging
- ✓ Easy restore

Your old `monitor_and_sync.sh` can be deleted. The new system is much better! 🎉
