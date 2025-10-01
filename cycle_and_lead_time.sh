#!/bin/zsh
# Script to calculate mean Cycle Time and Lead Time from Jira CSV export, excluding Epics
# Usage: ./cycle_and_lead_time.sh MT_Analytics_2025-09-30.csv

csv_file="$1"
if [[ -z "$csv_file" || ! -f "$csv_file" ]]; then
  echo "Usage: $0 <csv_file>"
  exit 1
fi

# Find column numbers for relevant stages
title_line=$(head -1 "$csv_file")
ready_col=$(echo "$title_line" | awk -F, '{for(i=1;i<=NF;i++) if($i=="Ready for Development") print i}')
refine_col=$(echo "$title_line" | awk -F, '{for(i=1;i<=NF;i++) if($i=="Refinement") print i}')
done_col=$(echo "$title_line" | awk -F, '{for(i=1;i<=NF;i++) if($i=="Done") print i}')
issuetype_col=$(echo "$title_line" | awk -F, '{for(i=1;i<=NF;i++) if($i=="Issue Type") print i}')

if [[ -z "$ready_col" || -z "$refine_col" || -z "$done_col" || -z "$issuetype_col" ]]; then
  echo "Error: Could not find all required columns."
  exit 1
fi

# Function to convert yyyy-mm-dd to epoch days
date_to_epoch() {
  date -j -f "%Y-%m-%d" "$1" "+%s" 2>/dev/null
}

# Calculate Mean Cycle Time and Lead Time from CSV, excluding Epics
awk -F, -v ready_col="$ready_col" -v refine_col="$refine_col" -v done_col="$done_col" -v issuetype_col="$issuetype_col" '
  function date_to_epoch(date,   cmd, epoch) {
    cmd = "date -j -f \"%Y-%m-%d\" \"" date "\" +%s"
    cmd | getline epoch
    close(cmd)
    return epoch
  }
  NR > 1 {
    issuetype = $issuetype_col
    if (issuetype == "Epic") next
    ready = $ready_col
    refine = $refine_col
    done = $done_col
    # Cycle Time: from ready to done
    if (ready != "" && done != "") {
      start_epoch = date_to_epoch(ready)
      done_epoch = date_to_epoch(done)
      if (start_epoch && done_epoch) {
        cycle_days = int((done_epoch - start_epoch) / 86400)
        csum += cycle_days
        ccount++
      }
    }
    # Lead Time: from refine to done
    if (refine != "" && done != "") {
      start_epoch = date_to_epoch(refine)
      done_epoch = date_to_epoch(done)
      if (start_epoch && done_epoch) {
        lead_days = int((done_epoch - start_epoch) / 86400)
        lsum += lead_days
        lcount++
      }
    }
  }
  END {
    if (ccount > 0)
      print "Mean Cycle Time (days):", csum / ccount
    else
      print "No valid tickets for Cycle Time."
    if (lcount > 0)
      print "Mean Lead Time (days):", lsum / lcount
    else
      print "No valid tickets for Lead Time."
  }
' "$csv_file"
