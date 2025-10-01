#!/bin/zsh
# Script to calculate GitLab pipeline failure rate for main branch
# Usage: ./gitlab_pipeline_failure_rate.sh

CONFIG_FILE="script_config.env"
if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "Config file $CONFIG_FILE not found."
  exit 1
fi
source "$CONFIG_FILE"

if [[ -z "$GITLAB_TOKEN" || -z "$GITLAB_URL" || -z "$PROJECT_IDS" || -z "$DAYS_TO_CHECK" ]]; then
  echo "Missing configuration in $CONFIG_FILE. GITLAB_TOKEN, GITLAB_URL, PROJECT_IDS and DAYS_TO_CHECK required."
  exit 1
fi

# Calculate the date DAYS_TO_CHECK days ago in ISO 8601 format
START_DATE=$(date -v -${DAYS_TO_CHECK}d "+%Y-%m-%dT00:00:00Z")

# Loop through each project in PROJECT_IDS (semi-colon delimited)
projects=("${(@s/;/)PROJECT_IDS}")
for project in "${projects[@]}"; do
  project=$(echo "$project" | xargs)
  if [[ -z "$project" ]]; then
    continue
  fi
  PROJECT_NAME=$(echo "$project" | awk -F: '{print $1}')
  PROJECT_ID_VAL=$(echo "$project" | awk -F: '{print $2}')
  if [[ -z "$PROJECT_NAME" || -z "$PROJECT_ID_VAL" ]]; then
    echo "Skipping invalid PROJECT_IDS entry: $project"
    continue
  fi

  # Initialize counters
  TOTAL=0
  SUCCESS=0
  FAILED=0
  PAGE=1
  PER_PAGE=100

  while true; do
    response=$(curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "$GITLAB_URL/api/v4/projects/$PROJECT_ID_VAL/pipelines?ref=main&updated_after=$START_DATE&per_page=$PER_PAGE&page=$PAGE")
    count=$(echo "$response" | jq '. | length')
    if [[ $count -eq 0 ]]; then
      break
    fi
    TOTAL=$((TOTAL + count))
    SUCCESS_PAGE=$(echo "$response" | jq '[.[] | select(.status=="success")] | length')
    FAILED_PAGE=$(echo "$response" | jq '[.[] | select(.status=="failed")] | length')
    SUCCESS=$((SUCCESS + SUCCESS_PAGE))
    FAILED=$((FAILED + FAILED_PAGE))
    PAGE=$((PAGE + 1))
  done

  if [[ $TOTAL -eq 0 ]]; then
    echo "No pipeline runs found for main branch in the last $DAYS_TO_CHECK days for project $PROJECT_NAME ($PROJECT_ID_VAL)."
    continue
  fi

  FAILURE_RATE=$(awk "BEGIN {printf \"%.2f\", ($FAILED/$TOTAL)*100}")

  # Output results
  echo "Project name: $PROJECT_NAME"
  echo "Project ID: $PROJECT_ID_VAL"
  echo "Total pipeline runs for main branch in the last $DAYS_TO_CHECK days: $TOTAL"
  echo "Number of successes: $SUCCESS"
  echo "Number of failures: $FAILED"
  echo "Failure rate: $FAILURE_RATE%"
  echo "-----------------------------"
done
