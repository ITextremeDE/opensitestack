#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 5 || ! "$1" =~ ^candidate-[0-9]+-[0-9]+$ || ! -f "$2" ]]; then
  echo 'Usage: verify-release-consumers.sh CANDIDATE_TAG ARCHIVE AVAL_RUN ITEXTREME_RUN PERSONAL_RUN' >&2
  exit 2
fi

candidate=$1
sha256=$(shasum -a 256 "$2" | cut -d ' ' -f 1)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

verify_consumer() {
  local repository=$1 run=$2 commit proof
  [[ "$run" =~ ^[0-9]+$ ]]
  commit=$(gh run view "$run" --repo "$repository" --json conclusion,event,headBranch,headSha,workflowName \
    --jq 'select(.conclusion == "success" and .event == "workflow_dispatch" and .headBranch == "main" and .workflowName == "OpenSiteStack candidate") | .headSha')
  if [[ ! "$commit" =~ ^[0-9a-f]{40}$ ]]; then
    printf 'No successful release check on main for %s run %s.\n' "$repository" "$run" >&2
    return 1
  fi

  proof="$scratch/${repository##*/}"
  gh run download "$run" --repo "$repository" --name opensitestack-release-proof --dir "$proof"
  jq -e --arg candidate "$candidate" --arg sha256 "$sha256" \
    --arg repository "$repository" --arg commit "$commit" \
    '. == {candidate: $candidate, sha256: $sha256, repository: $repository, commit: $commit}' \
    "$proof/opensitestack-release-proof.json" >/dev/null
  printf '%s %s checked %s\n' "$repository" "$commit" "$sha256"
}

verify_consumer AVAL-AG/aval.ag "$3"
verify_consumer ITextremeDE/itextreme.de "$4"
verify_consumer juergen-schadek/juergen-schadek.de "$5"
