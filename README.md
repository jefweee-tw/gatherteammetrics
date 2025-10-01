# GatherTeamMetrics Cycle Time Script

This repository contains a shell script to calculate the mean Cycle Time for Jira tickets from a CSV export.

## Prerequisites
- macOS (tested)
- zsh shell
- The CSV file exported from Jira, with columns: Backlog, Refinement, Ready for Development, In Progress, Code Review, Review, Done (containing dates in yyyy-mm-dd format indicating when a ticket moved into that stage)

## Usage
1. Place your Jira CSV file (e.g., `MT_Analytics_2025-09-30.csv`) in this directory.
2. Make the script executable:
   ```zsh
   chmod +x cycle_and_lead_time.sh
   ```
3. Run the script with your CSV file as an argument:
   ```zsh
   ./cycle_and_lead_time.sh MT_Analytics_2025-09-30.csv
   ```
4. The script will output the mean Cycle Time (in days) for all tickets with valid dates.

## What is Cycle Time?
Cycle Time is calculated as the number of days between the date a ticket enters "Ready for Development" and the date it reaches "Done".

## Troubleshooting
- Ensure your CSV file contains the required columns with dates in `yyyy-mm-dd` format.
- If you see an error about missing columns, check your CSV header for correct column names.

## License
MIT

## GitLab Pipeline Failure Rate Script

This repository also contains a shell script to calculate the failure rate of pipeline runs triggered for the main branch of a given GitLab project.

### Prerequisites
- macOS (tested)
- zsh shell
- jq installed (`brew install jq`)
- A GitLab personal access token with API access

### Configuration
1. Create or edit the file `gitlab_config.env` in this directory with the following content:
   ```sh
   GITLAB_TOKEN="your_gitlab_token_here"
   GITLAB_URL="https://gitlab.com"
   PROJECT_ID="your_project_id_here"
   ```
   Replace the values with your actual GitLab token, URL, and project ID.

### Usage
1. Make the script executable:
   ```zsh
   chmod +x gitlab_pipeline_failure_rate.sh
   ```
2. Run the script:
   ```zsh
   ./gitlab_pipeline_failure_rate.sh
   ```
3. The script will output:
   - Total number of pipeline runs for the main branch
   - Number of successes
   - Number of failures
   - Failure rate as a percentage

### Troubleshooting
- Ensure your token has access to the project and API.
- Make sure jq is installed and available in your PATH.
- If you see errors about missing configuration, check your `gitlab_config.env` file.
