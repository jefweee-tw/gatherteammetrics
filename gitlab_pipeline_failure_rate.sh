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

calculate_main_branch_failure_rate(){
    MAIN_TOTAL=0
    MAIN_SUCCESS=0
    MAIN_FAILED=0

    PAGE=1
    PER_PAGE=100

    while true; do
      response=$(curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "$GITLAB_URL/api/v4/projects/$PROJECT_ID_VAL/pipelines?ref=main&updated_after=$START_DATE&per_page=$PER_PAGE&page=$PAGE")
      count=$(echo "$response" | jq '. | length')
      if [[ $count -eq 0 ]]; then
        break
      fi
      MAIN_TOTAL=$((MAIN_TOTAL + count))
      SUCCESS_PAGE=$(echo "$response" | jq '[.[] | select(.status=="success")] | length')
      FAILED_PAGE=$(echo "$response" | jq '[.[] | select(.status=="failed")] | length')
      MAIN_SUCCESS=$((MAIN_SUCCESS + SUCCESS_PAGE))
      MAIN_FAILED=$((MAIN_FAILED + FAILED_PAGE))
      PAGE=$((PAGE + 1))
    done

    if [[ $MAIN_TOTAL -eq 0 ]]; then
      echo "No pipeline runs found for main branch in the last $DAYS_TO_CHECK days for project $PROJECT_NAME ($PROJECT_ID_VAL)."
      return
    fi

    FAILURE_RATE=$(awk "BEGIN {printf \"%.2f\", ($MAIN_FAILED/$MAIN_TOTAL)*100}")

    echo "Main Branch Pipelines:"
    echo "Total pipeline runs in the last $DAYS_TO_CHECK days: $MAIN_TOTAL"
    echo "Number of successes: $MAIN_SUCCESS"
    echo "Number of failures: $MAIN_FAILED"
    echo "Failure rate: $FAILURE_RATE%"
    echo "-----------------------------"
}

calculate_mr_pipeline_failure_rate(){
    MR_TOTAL=0
    MR_SUCCESS=0
    MR_FAILED=0

    PAGE=1
    PER_PAGE=100

    while true; do
      response=$(curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "$GITLAB_URL/api/v4/projects/$PROJECT_ID_VAL/pipelines?updated_after=$START_DATE&per_page=$PER_PAGE&page=$PAGE")
      count=$(echo "$response" | jq '. | length')
      if [[ $count -eq 0 ]]; then
        break
      fi
      for row in $(echo "$response" | jq -c '.[]'); do
        pipe_source=$(echo "$row" | jq -r '.source')
        pipe_status=$(echo "$row" | jq -r '.status')
        if [[ "$pipe_source" == "merge_request_event" ]]; then
          MR_TOTAL=$((MR_TOTAL + 1))
          if [[ "$pipe_status" == "success" ]]; then
            MR_SUCCESS=$((MR_SUCCESS + 1))
          elif [[ "$pipe_status" == "failed" ]]; then
            MR_FAILED=$((MR_FAILED + 1))
          fi
        fi
      done
      PAGE=$((PAGE + 1))
    done

    if [[ $MR_TOTAL -eq 0 ]]; then
      echo "No MR pipelines (source=merge_request_event) found in the last $DAYS_TO_CHECK days for project $PROJECT_NAME ($PROJECT_ID_VAL)."
      return
    fi

    MR_FAILURE_RATE=$(awk "BEGIN {printf \"%.2f\", ($MR_FAILED/$MR_TOTAL)*100}")

    echo "Merge Request Pipelines:"
    echo "Total pipeline runs in the last $DAYS_TO_CHECK days: $MR_TOTAL"
    echo "Number of successes: $MAIN_SUCCESS"
    echo "Number of failures: $MR_SUCCESS"
    echo "Failure rate: $MR_FAILED%"
    echo "-----------------------------"
}


# Loop through each project in PROJECT_IDS (semi-colon delimited)
echo "============================="
echo "PIPELINE ANALYSIS REPORT"
echo "============================="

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

  echo "Project name: $PROJECT_NAME"
  echo "Project ID: $PROJECT_ID_VAL"
  echo "-----------------------------"

  calculate_main_branch_failure_rate
  calculate_mr_pipeline_failure_rate
done
