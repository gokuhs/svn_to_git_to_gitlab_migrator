#!/bin/bash

# ==============================================================================
# GITLAB PROJECT PROVISIONING SCRIPT
# ==============================================================================
#
# Author: Gokuhs
# Version: 2.3
#
# This script takes a directory of local Git repositories and automatically
# creates them as projects on a self-hosted GitLab instance using the API,
# then pushes all branches and tags.
#
# FEATURES:
# - Creates projects via GitLab API if they don't exist.
# - Supports non-standard SSH ports for Git operations.
# - Supports optional Basic Authentication (e.g., Apache .htpasswd) for the
#   API calls.
#
# HOW TO USE:
# 1. Run the 'svn_to_git_migrator.sh' script first to create the local Git repos.
# 2. In the GitLab UI, create a Personal Access Token with 'api' scope.
# 3. Find the Namespace ID for the group/user where projects will be created.
# 4. Fill in all variables in the CONFIGURATION section below.
# 5. Run the script.
#
# ==============================================================================

# --- CONFIGURATION (EDIT THESE LINES) ---

# Directory where the 'svn_to_git_migrator.sh' script left the local Git repos.
LOCAL_GIT_REPOS_DIR="/PATH/TO/GIT"

# Your GitLab instance's domain name.
GITLAB_INSTANCE="url.togit.instance"

# The SSH port your GitLab server is listening on. (Default is 22)
GITLAB_SSH_PORT="22"

# --- GitLab API Settings ---
# Your Personal Access Token with 'api' scope.
GITLAB_PRIVATE_TOKEN="YOUR_PERSONAL_ACCESS_TOKEN"

# The numeric ID of the group or user namespace to create projects in.
GITLAB_NAMESPACE_ID="YOUR_GROUP_OR_USER_NAMESPACE_ID"

# The path of the group/user for the SSH URL (e.g., "my-group" or "my-username").
GITLAB_GROUP_PATH="YOUR_GROUP_NAME" 

# --- Optional: Apache Basic Authentication ---
# Fill these in ONLY if your GitLab instance is behind .htpasswd protection.
# Leave them empty ("") to disable.
APACHE_USER=""
APACHE_PASS=""

# --- END OF CONFIGURATION ---

echo "Starting project creation and push to GitLab..."
cd "$LOCAL_GIT_REPOS_DIR" || { echo "ERROR: Could not find directory $LOCAL_GIT_REPOS_DIR"; exit 1; }

for project_name in */; do
  project_name=${project_name%/}
  
  echo "----------------------------------------------------"
  echo "Processing project: $project_name"
  echo "----------------------------------------------------"

  # --- Conditionally build curl options for Apache auth ---
  CURL_OPTS=()
  if [ -n "$APACHE_USER" ]; then
    echo "--> Using Apache Basic Authentication for the API call."
    CURL_OPTS+=(--user "${APACHE_USER}:${APACHE_PASS}")
  fi

  echo "--> Attempting to create project '$project_name' via GitLab API..."
  API_RESPONSE=$(curl --silent "${CURL_OPTS[@]}" \
       --request POST \
       --header "PRIVATE-TOKEN: ${GITLAB_PRIVATE_TOKEN}" \
       --header "Content-Type: application/json" \
       --data "{ \"name\": \"${project_name}\", \"namespace_id\": ${GITLAB_NAMESPACE_ID}, \"visibility\": \"private\" }" \
       "https://${GITLAB_INSTANCE}/api/v4/projects")
  
  # Check if the API response indicates the project already exists
  if [[ "$API_RESPONSE" == *"already been taken"* ]]; then
      echo "--> Project '$project_name' already exists in GitLab. Skipping creation."
  else
      echo "--> API Response: Project created or already existed."
  fi
  
  cd "$project_name" || continue
  
  # --- Build the remote URL using the ssh:// format to include the port ---
  GITLAB_REMOTE_URL="ssh://git@$GITLAB_INSTANCE:$GITLAB_SSH_PORT/$GITLAB_GROUP_PATH/$project_name.git"
  
  echo "--> Setting git remote 'gitlab' to: $GITLAB_REMOTE_URL"
  git remote remove gitlab &> /dev/null
  git remote add gitlab "$GITLAB_REMOTE_URL"

  echo "--> Pushing all branches and tags to GitLab..."
  if git push --all gitlab && git push --tags gitlab; then
      echo "--> SUCCESS: Project '$project_name' was pushed successfully!"
  else
      echo "--> ERROR: Push failed for project '$project_name'. Please check Git errors above and SSH key configuration."
      # You can choose to have the script exit on failure by adding 'exit 1' here.
  fi
  
  cd ..
done

echo "===================================================="
echo "UPLOAD PROCESS COMPLETED"
echo "===================================================="
