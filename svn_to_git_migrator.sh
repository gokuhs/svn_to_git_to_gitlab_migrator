#!/bin/bash

# ==============================================================================
# ROBUST SVN TO GIT MIGRATION SCRIPT
# ==============================================================================
#
# Author: Gokuhs
# Version: 5.0
#
# This script automates the migration of multiple SVN repositories to individual
# Git repositories.
#
# FEATURES:
# - Auto-discovery of projects from a parent directory.
# - Auto-generates a template authors file by scanning all SVN commit history.
# - Resumable: If the script fails, it can be re-run. It will skip successfully
#   migrated projects and retry the failed one from a clean state.
# - Intelligent: Automatically detects repository structure (standard vs. flat)
#   and uses the appropriate migration strategy.
# - Stable: Uses only native 'git svn' commands, avoiding external wrappers.
#
# HOW TO USE:
# 1. Configure the 3 paths in the CONFIGURATION section below.
# 2. Run the script for the first time: ./svn_to_git_migrator.sh
#    - The script will generate the 'authors.txt' file and then stop.
# 3. Edit the generated 'authors.txt' file with the correct full names and emails.
# 4. Run the script for a second time.
#    - It will now detect that the authors file is ready and will begin
#      migrating all the projects.
#
# ==============================================================================

# --- CONFIGURATION (EDIT THESE 3 LINES) ---

# 1. Path to the parent directory CONTAINING all your SVN project folders.
#    Each subdirectory here is assumed to be an individual project.
SVN_PARENT_DIR="/var/svn"

# 2. Absolute path for the authors file that will be created/read.
AUTHORS_FILE="/var/migration/authors.txt"

# 3. Destination directory where the new Git repositories will be created.
GIT_DEST_DIR="/var/git_migrated"

# --- END OF CONFIGURATION ---


# --- SCRIPT LOGIC (DO NOT MODIFY BELOW THIS LINE) ---

PLACEHOLDER="Full Name <email@example.com>"
SUCCESS_MARKER_FILENAME=".migration_success"

# Function to print timestamped status messages
log() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] - $1"
}

# --- PHASE 1: AUTHORS FILE GENERATION ---

if [ ! -f "$AUTHORS_FILE" ]; then
  log "PHASE 1: Authors file not found. Generating it at '$AUTHORS_FILE'..."
  
  if [ ! -d "$SVN_PARENT_DIR" ]; then
    log "ERROR: The SVN parent directory '$SVN_PARENT_DIR' does not exist."
    exit 1
  fi

  # Create parent directory for the authors file if it doesn't exist
  mkdir -p "$(dirname "$AUTHORS_FILE")"

  TEMP_AUTHORS_FILE=$(mktemp)
  
  log "Scanning projects in '$SVN_PARENT_DIR' to extract usernames..."

  for project_path in "$SVN_PARENT_DIR"/*; do
    if [ -d "$project_path" ]; then
      project_name=$(basename "$project_path")
      log "-> Analyzing log for '$project_name'..."
      # Use svn log with XML for robust data extraction.
      # Extract content from <author> tags and append to a temporary file.
      svn log "file://$project_path" --xml | grep -oP '(?<=<author>).*?(?=</author>)' >> "$TEMP_AUTHORS_FILE"
    fi
  done

  # Create the final authors file with unique, sorted users and the template format
  log "Creating final authors file at '$AUTHORS_FILE'..."
  sort -u "$TEMP_AUTHORS_FILE" | awk -v placeholder=" = $PLACEHOLDER" '{print $0 placeholder}' > "$AUTHORS_FILE"
  
  # Clean up the temporary file
  rm "$TEMP_AUTHORS_FILE"

  log "ACTION REQUIRED! The authors file has been generated at '$AUTHORS_FILE'."
  log "Please edit it and replace '$PLACEHOLDER' with the real data for each user."
  log "Re-run this script once you are done."
  exit 0
fi

# --- PHASE 2: REPOSITORY MIGRATION ---

# Check if the authors file still contains placeholders
if [ -f "$AUTHORS_FILE" ] && grep -q "$PLACEHOLDER" "$AUTHORS_FILE"; then
  log "ACTION REQUIRED! The authors file '$AUTHORS_FILE' still contains placeholders."
  log "Please edit it with real names and emails before proceeding."
  exit 1
fi

log "PHASE 2: Authors file verified. Starting repository migration..."
mkdir -p "$GIT_DEST_DIR"

for project_path in "$SVN_PARENT_DIR"/*; do
  if [ -d "$project_path" ]; then
    project_name=$(basename "$project_path")
    dest_project_path="$GIT_DEST_DIR/$project_name"
    success_marker_path="$dest_project_path/$SUCCESS_MARKER_FILENAME"

    log "----------------------------------------------------"
    log ">>> Checking project: '$project_name'"
    
    # Check for a success marker to make the script resumable
    if [ -f "$success_marker_path" ]; then
        log "--> SUCCESS marker found. This project was already migrated successfully. Skipping."
        continue
    fi

    log "--> No success marker found. Proceeding with migration."

    # Clean up any previous failed attempt before retrying
    if [ -d "$dest_project_path" ]; then
        log "--> Found a partial/failed directory. Cleaning it up before retrying."
        rm -rf "$dest_project_path"
    fi

    svn_repo_url="file://$project_path"
    
    log "--> Checking SVN structure for '$project_name'..."
    
    # --- Simplified Logic using only git-svn ---
    # This avoids dependency on external wrappers like svn2git.
    (
        cd "$GIT_DEST_DIR" || exit
        # Check if the repository has a standard trunk/branches/tags layout.
        if svn list "$svn_repo_url" | grep -q "trunk/"; then
            log "--> 'trunk/' directory found. Using 'git svn clone --stdlayout'."
            git svn clone --stdlayout "$svn_repo_url" --authors-file="$AUTHORS_FILE" --no-metadata "$project_name"
        else
            log "--> No 'trunk/' directory found. Using standard 'git svn clone' for a flat repository."
            git svn clone "$svn_repo_url" --authors-file="$AUTHORS_FILE" --no-metadata "$project_name"
        fi
    )
    # --- End of Simplified Logic ---
    
    # Capture the exit code of the subshell
    EXIT_CODE=$?

    # Check the exit code. Halt on failure.
    if [ $EXIT_CODE -ne 0 ]; then
        log ">>> FATAL ERROR! Migration failed for project '$project_name'."
        log ">>> The script will now exit. To retry, simply run the script again."
        exit 1
    else
        log ">>> SUCCESS! Project '$project_name' has been migrated."
        # Create the success marker file upon completion.
        log "--> Creating success marker file."
        mkdir -p "$dest_project_path"
        touch "$success_marker_path"
    fi
    echo "" # Blank line for readability
  fi
done

log "===================================================="
log "MIGRATION PROCESS COMPLETED SUCCESSFULLY"
log "===================================================="
