# Obsidian Vault Backup System - Complete Guide

## Overview

This backup system automatically backs up your Obsidian vaults to iCloud Drive on a schedule. It's designed to work **alongside** your LiveSync setup, providing an additional layer of protection.

### Why This Approach?

**Why NOT fswatch?**
- Fires on every single file change (dozens per minute while editing)
- Can cause sync conflicts if backing up while you're editing
- Resource intensive (constant monitoring)
- Overkill for backups (you don't need instant backups)

**Why scheduled backups with change detection?**
- Runs every 2 hours (configurable)
- Only backs up if files actually changed (smart!)
- No performance impact
- Predictable and easy to debug
- Maximum 2 hours of data loss (very acceptable)

**Why iCloud for backups?**
- Separate from LiveSync (different failure modes)
- Accessible from all your Apple devices
- Versioning built-in (iCloud keeps old versions)
- Free storage (if you have iCloud+)

---

## What Gets Backed Up

### Included ✓
- All vault content (markdown files, attachments, etc.)
- Plugin configurations
- Community plugin installations
- Themes and CSS snippets
- .obsidian settings (except device-specific files)

### Excluded ✗
- `workspace.json` (device-specific)
- `workspace-mobile.json` (device-specific)
- `.obsidian/Cache/` (temporary data)
- `.trash/` (deleted files)
- `.DS_Store` (Mac junk)

---

## Installation

### Step 1: Download the Files

You should have three files:
1. `obsidian_backup.sh` - The backup script
2. `com.obsidian.backup.plist` - The schedule configuration
3. `install_backup_system.sh` - Installation helper

### Step 2: Run the Installer

```bash
# Navigate to where you downloaded the files
cd ~/Downloads

# Make installer executable
chmod +x install_backup_system.sh

# Run it
./install_backup_system.sh
```

This will:
- Copy scripts to `~/.obsidian/`
- Install launchd configuration
- Load and start the backup job
- Run an initial backup test

### Step 3: Verify Installation

```bash
# Check if job is running
launchctl list | grep obsidian

# You should see:
# 0	0	com.obsidian.backup

# View the log
tail -f ~/.obsidian/backup.log
```

---

## Usage

### Automatic Backups

Once installed, backups run automatically every 2 hours. No action needed!

### Manual Backup

Run a backup immediately:

```bash
~/.obsidian/obsidian_backup.sh
```

### View Logs

```bash
# Real-time log viewing
tail -f ~/.obsidian/backup.log

# View last 50 lines
tail -50 ~/.obsidian/backup.log

# Search for errors
grep ERROR ~/.obsidian/backup.log
```

### Check Backup Location

```bash
# Open in Finder
open ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/

# List backups
ls -lht ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/

# Check latest backup
ls -lh ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/
```

---

## Configuration

### Change Backup Frequency

Edit `~/Library/LaunchAgents/com.obsidian.backup.plist`:

**Every 2 hours (current default):**
```xml
<key>StartInterval</key>
<integer>7200</integer>
```

**Every 1 hour:**
```xml
<key>StartInterval</key>
<integer>3600</integer>
```

**Every 4 hours:**
```xml
<key>StartInterval</key>
<integer>14400</integer>
```

After changing, reload:
```bash
launchctl unload ~/Library/LaunchAgents/com.obsidian.backup.plist
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist
```

### Schedule Specific Times

Instead of intervals, run at specific times (e.g., 9am, 1pm, 6pm, 10pm):

Edit `~/Library/LaunchAgents/com.obsidian.backup.plist`:

Comment out `StartInterval` and uncomment `StartCalendarInterval`:

```xml
<!-- Run every 2 hours
<key>StartInterval</key>
<integer>7200</integer>
-->

<!-- Run at specific times -->
<key>StartCalendarInterval</key>
<array>
    <dict>
        <key>Hour</key>
        <integer>9</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <dict>
        <key>Hour</key>
        <integer>13</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <dict>
        <key>Hour</key>
        <integer>18</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <dict>
        <key>Hour</key>
        <integer>22</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
</array>
```

### Keep More/Fewer Backups

Edit `~/.obsidian/obsidian_backup.sh`:

```bash
MAX_BACKUPS=10  # Change this number
```

Common values:
- `5` = Keep last 5 backups (~10 hours of history with 2-hour schedule)
- `10` = Keep last 10 backups (~20 hours)
- `20` = Keep last 20 backups (~40 hours)
- `50` = Keep last 50 backups (~4 days)

### Change Backup Location

Edit `~/.obsidian/obsidian_backup.sh`:

```bash
BACKUP_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Backups/Obsidian_Backups"
```

Alternative locations:
```bash
# Dropbox
BACKUP_DIR="$HOME/Dropbox/Obsidian_Backups"

# External drive
BACKUP_DIR="/Volumes/MyBackupDrive/Obsidian_Backups"

# Different iCloud folder
BACKUP_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Obsidian_Backups"
```

---

## Restoring from Backup

### Full Vault Restore

If you need to restore an entire vault:

```bash
# 1. List available backups
ls -lht ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/

# 2. Choose a backup (e.g., backup_20251128_140530)
BACKUP="backup_20251128_140530"

# 3. Restore to a safe location first (for inspection)
rsync -av \
    ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/$BACKUP/ \
    ~/Desktop/restored_vault_temp/

# 4. If it looks good, restore over your current vault
# BE CAREFUL - this will overwrite your current vault!
rsync -av --delete \
    ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/$BACKUP/mymind/ \
    ~/Obsidian/mymind/
```

### Restore Single File

```bash
# Find the file in a backup
find ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/ -name "filename.md"

# Copy it back
cp ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/mymind/path/to/file.md \
   ~/Obsidian/mymind/path/to/
```

### Find File in Old Backups

```bash
# Search all backups for a file
for backup in ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/backup_*/; do
    if [ -f "$backup/mymind/Projects/important-note.md" ]; then
        echo "Found in: $(basename $backup)"
        ls -lh "$backup/mymind/Projects/important-note.md"
    fi
done
```

---

## Troubleshooting

### Check If Backup Job Is Running

```bash
launchctl list | grep obsidian
```

**Expected output:**
```
0	0	com.obsidian.backup
```

**If nothing appears:**
Job is not loaded. Load it:
```bash
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist
```

### Check Logs for Errors

```bash
# Main log
cat ~/.obsidian/backup.log

# System logs (if job is crashing)
cat ~/.obsidian/backup_stderr.log
```

### Backups Not Running

**Check 1: Is job loaded?**
```bash
launchctl list | grep obsidian
```

**Check 2: View recent log entries**
```bash
tail -20 ~/.obsidian/backup.log
```

**Check 3: Test manual backup**
```bash
~/.obsidian/obsidian_backup.sh
```

If manual backup works but automatic doesn't, the plist might be misconfigured.

### "No Changes Detected" Every Time

The script uses checksums to detect changes. If it always says "no changes", but you know you've made changes:

```bash
# Delete checksum file to force backup
rm ~/.obsidian/last_backup_checksum

# Run backup
~/.obsidian/obsidian_backup.sh
```

### iCloud Upload Slow

iCloud can be slow to upload, especially for large vaults. This is normal.

Check iCloud status:
```bash
# Open iCloud preferences
open ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
```

In Finder, you'll see cloud icons:
- ☁️ = Uploading
- ✓ = Uploaded

### Permission Errors

If you get permission errors:

```bash
# Fix permissions on backup script
chmod +x ~/.obsidian/obsidian_backup.sh

# Fix permissions on plist
chmod 644 ~/Library/LaunchAgents/com.obsidian.backup.plist
```

### Backup Disk Full

If backups are filling up your iCloud:

**Option 1: Keep fewer backups**
Edit `~/.obsidian/obsidian_backup.sh` and change:
```bash
MAX_BACKUPS=5  # Keep fewer backups
```

**Option 2: Use local storage instead**
Edit `~/.obsidian/obsidian_backup.sh` and change:
```bash
BACKUP_DIR="$HOME/Documents/Obsidian_Backups"  # Local, not iCloud
```

**Option 3: Manually delete old backups**
```bash
# Delete backups older than 7 days
find ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/ \
    -name "backup_*" -type d -mtime +7 -exec rm -rf {} \;
```

---

## Advanced Usage

### Exclude Additional Files/Folders

Edit `~/.obsidian/obsidian_backup.sh` and add to the rsync excludes:

```bash
rsync -av \
    --exclude=".DS_Store" \
    --exclude="*/\.obsidian/workspace.json" \
    --exclude="*/\.trash/" \
    --exclude="*/.git/" \               # Add this
    --exclude="*/huge-folder/" \        # Add this
    --delete \
    "$SOURCE_DIR/" \
    "$BACKUP_TARGET/"
```

### Backup Notification

Add a notification when backup completes. Install `terminal-notifier` first:

```bash
brew install terminal-notifier
```

Then add to `~/.obsidian/obsidian_backup.sh` at the end:

```bash
# After successful backup
terminal-notifier -title "Obsidian Backup" \
    -message "Backup completed successfully" \
    -sound default
```

### Email Notification on Failure

Add this to `~/.obsidian/obsidian_backup.sh` in the `error_exit` function:

```bash
error_exit() {
    log "ERROR: $1"
    echo "Backup failed: $1" | mail -s "Obsidian Backup Failed" your@email.com
    exit 1
}
```

### Monitor Backup Size

Add this command to see total backup size:

```bash
du -sh ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
```

Add to cron to get weekly reports:
```bash
# Add to crontab (crontab -e)
0 9 * * 1 du -sh ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/ | mail -s "Weekly Backup Report" your@email.com
```

---

## Uninstallation

If you want to remove the backup system:

```bash
# Stop and unload the job
launchctl unload ~/Library/LaunchAgents/com.obsidian.backup.plist

# Remove files
rm ~/Library/LaunchAgents/com.obsidian.backup.plist
rm ~/.obsidian/obsidian_backup.sh
rm ~/.obsidian/backup.log
rm ~/.obsidian/last_backup_checksum

# Optionally remove backups (careful!)
# rm -rf ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
```

---

## FAQ

### Q: Will this conflict with LiveSync?

**No.** This backup system only **reads** your vaults, it never writes to them. LiveSync won't see any changes from the backup system.

### Q: Do I need this if I have LiveSync?

**Yes, highly recommended.** Here's why:
- LiveSync can corrupt (as you experienced)
- LiveSync doesn't version files well
- Server could fail
- Human error (you delete something)
- Multiple failure modes = more safety

Think of it as: LiveSync = real-time sync, Backups = disaster recovery.

### Q: How much disk space do backups use?

Roughly: `vault_size × MAX_BACKUPS`

Example:
- Your vault = 500 MB
- MAX_BACKUPS = 10
- Total = ~5 GB

iCloud deduplication might make it smaller in practice.

### Q: Can I use this with Dropbox instead of iCloud?

**Yes!** Edit `BACKUP_DIR` in `~/.obsidian/obsidian_backup.sh`:

```bash
BACKUP_DIR="$HOME/Dropbox/Obsidian_Backups"
```

### Q: Will this run when my Mac is asleep?

**No.** macOS won't run scheduled tasks while asleep. But when you wake your Mac, the job will run on the next scheduled interval.

If you want it to run immediately on wake, add this to the plist:

```xml
<key>StartOnMount</key>
<true/>
```

### Q: What happens if backup runs while I'm editing?

**No problem.** rsync copies files atomically. You might see a slightly inconsistent backup (mid-edit), but it won't corrupt anything. Next backup will capture the complete changes.

### Q: Can I backup to multiple locations?

**Yes!** Duplicate the entire setup with different names:

```bash
# Copy script
cp ~/.obsidian/obsidian_backup.sh ~/.obsidian/obsidian_backup_dropbox.sh

# Edit to change BACKUP_DIR to Dropbox

# Copy plist with new name
cp ~/Library/LaunchAgents/com.obsidian.backup.plist ~/Library/LaunchAgents/com.obsidian.backup.dropbox.plist

# Edit to change script path and label

# Load both
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.plist
launchctl load ~/Library/LaunchAgents/com.obsidian.backup.dropbox.plist
```

---

## Maintenance

### Weekly Check

Once a week, verify backups are working:

```bash
# Check log for recent activity
tail -50 ~/.obsidian/backup.log

# Check backup count
ls ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/ | wc -l

# Check latest backup size
du -sh ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/latest/
```

### Monthly Cleanup

```bash
# Clear old logs (keep last 1000 lines)
tail -1000 ~/.obsidian/backup.log > ~/.obsidian/backup.log.tmp
mv ~/.obsidian/backup.log.tmp ~/.obsidian/backup.log

# Verify iCloud upload status
open ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/
```

### Test Restore

Every few months, practice restoring a file to make sure backups actually work:

```bash
# Pick a random backup
RANDOM_BACKUP=$(ls ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/ | grep "^backup_" | tail -1)

# Restore a test file
cp ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/Obsidian_Backups/$RANDOM_BACKUP/mymind/some-file.md \
   ~/Desktop/restore-test.md

# Verify it's readable
open ~/Desktop/restore-test.md
```

---

## Integration with LiveSync Setup

This backup system is designed to work **alongside** your LiveSync setup from the previous guide. Here's how they complement each other:

| Feature | LiveSync | Backups |
|---------|----------|---------|
| **Real-time sync** | ✓ | ✗ |
| **Multi-device** | ✓ | ✗ |
| **Disaster recovery** | Limited | ✓✓✓ |
| **Historical versions** | ✗ | ✓ |
| **Offline access** | ✓ | ✗ |
| **Point-in-time restore** | ✗ | ✓ |
| **Corruption protection** | ✗ | ✓ |

**Recommended setup:**
1. Use LiveSync for daily work (real-time sync across devices)
2. Use backups for disaster recovery (can restore to any point)
3. Keep both running - they don't interfere with each other

---

## Summary

**What you have now:**
- ✓ Automatic backups every 2 hours
- ✓ Smart change detection (only backs up if needed)
- ✓ Keeps last 10 backups (configurable)
- ✓ Stored in iCloud (accessible anywhere)
- ✓ Complete logging
- ✓ Easy restore procedures

**Next steps:**
1. Let it run for a week
2. Check logs occasionally to verify it's working
3. Practice restoring a file to build confidence
4. Adjust schedule/retention as needed

**Remember:**
- Backups are automatic - no action needed!
- Check logs weekly: `tail -f ~/.obsidian/backup.log`
- Test restore monthly to verify backups work
- Maximum data loss = 2 hours (with default settings)

Your vaults are now protected! 🎉
