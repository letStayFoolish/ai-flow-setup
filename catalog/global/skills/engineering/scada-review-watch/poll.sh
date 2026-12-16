#!/usr/bin/env bash
interval="${1:-1800}"
submit_check_interval=60
state_file="$HOME/.claude/state/scada-review-watch.seen"
pending_file="$HOME/.claude/state/scada-review-watch.pending"
touch "$state_file" "$pending_file"

me=$(glab api user 2>&1) && me=$(jq -r .username <<< "$me") || {
  echo "ERROR glab auth: $me"
  exit 1
}

list_mrs() {
  glab api "projects/:fullpath/merge_requests?state=opened&wip=no&$1=$me&per_page=100"
}

already_commented() {
  glab api "projects/:fullpath/merge_requests/$1/notes?per_page=100" \
    | jq -e --arg me "$me" 'any(.[]; .system == false and .author.username == $me)' > /dev/null
}

poll_new_mrs() {
  if reviewer=$(list_mrs reviewer_username 2>&1) && assignee=$(list_mrs assignee_username 2>&1); then
    while read -r iid sha branch; do
      [ -z "$iid" ] && continue
      grep -qx "$iid $sha" "$state_file" && continue
      first_sighting=true
      grep -q "^$iid " "$state_file" && first_sighting=false
      echo "$iid $sha" >> "$state_file"
      if $first_sighting && already_commented "$iid"; then
        continue
      fi
      echo "MR !$iid $branch $sha"
    done < <(jq -rs --arg me "$me" \
      'add | unique_by(.iid) | .[] | select(.author.username != $me) | "\(.iid) \(.sha) \(.source_branch)"' \
      <<< "$reviewer $assignee")
  else
    echo "ERROR glab poll: $reviewer $assignee"
  fi
}

forget_pending() {
  sed -i "/^$1\$/d" "$pending_file"
}

poll_submitted_reviews() {
  local iid state drafts
  for iid in $(sort -u "$pending_file"); do
    state=$(glab api "projects/:fullpath/merge_requests/$iid" 2>/dev/null | jq -r .state) || continue
    if [ "$state" != "opened" ]; then
      forget_pending "$iid"
      continue
    fi
    drafts=$(glab api "projects/:fullpath/merge_requests/$iid/draft_notes?per_page=100" 2>/dev/null | jq length) || continue
    if [ "$drafts" = "0" ]; then
      forget_pending "$iid"
      echo "SUBMITTED !$iid"
    fi
  done
}

next_mr_poll=0
while true; do
  if [ "$(date +%s)" -ge "$next_mr_poll" ]; then
    poll_new_mrs
    next_mr_poll=$(( $(date +%s) + interval ))
  fi
  poll_submitted_reviews
  sleep "$submit_check_interval"
done
