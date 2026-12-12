"""Check explicit CLA assent on a PR. Only run this from the trusted default branch."""

import hashlib
import json
import os
from pathlib import Path
import re
from urllib.request import Request, urlopen

CONTEXT = "OpenPolis CLA"
QUERY = """
query($owner: String!, $repo: String!, $number: Int!, $after: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      state headRefOid
      author { ... on User { id login } }
      CONNECTION
    }
  }
}
"""
COMMITS = """
commits(first: 50, after: $after) {
  totalCount pageInfo { hasNextPage endCursor }
  nodes { commit { authors(first: 100) { totalCount nodes { user { id login } } } } }
}
"""
COMMENTS = """
comments(first: 100, after: $after) {
  totalCount pageInfo { hasNextPage endCursor }
  nodes {
    author { ... on User { id login } }
    body isMinimized lastEditedAt createdAt url
  }
}
"""


def signature():
    terms = Path("CLA.md").read_bytes()
    template = "I sign the LiberaNt LLC OpenPolis CLA v1.0 (SHA-256 HASH) for this pull request."
    if template.encode() not in terms.splitlines():
        raise RuntimeError("Review the signing statement for the current CLA version")
    return template.replace("HASH", hashlib.sha256(terms).hexdigest())


def api(endpoint, data=None):
    req = Request(endpoint, headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"],
                                     "Content-Type": "application/json"},
                  data=json.dumps(data).encode() if data else None)
    with urlopen(req, timeout=30) as response:
        return json.load(response)


def pages(variables, field, head):
    query = QUERY.replace("CONNECTION", {"commits": COMMITS, "comments": COMMENTS}[field])
    cursor, count = None, 0
    while True:
        result = api(os.environ["GITHUB_GRAPHQL_URL"],
                     {"query": query, "variables": dict(variables, after=cursor)})
        if result.get("errors"):
            raise RuntimeError("Incomplete GitHub response")
        pr = result["data"]["repository"]["pullRequest"]
        if pr["state"] != "OPEN" or pr["headRefOid"] != head:
            raise RuntimeError("Pull request changed during the check")
        data = pr[field]
        yield pr.get("author"), data["nodes"]
        count += len(data["nodes"])
        if not data["pageInfo"]["hasNextPage"]:
            if count != data["totalCount"]:
                raise RuntimeError("Incomplete PR data")
            return
        cursor = data["pageInfo"]["endCursor"]
        if not cursor:
            raise RuntimeError("Missing page cursor")


def authors(opener, commits):
    people = [opener]
    for item in commits:
        group = item["commit"]["authors"]
        if not group["nodes"] or len(group["nodes"]) != group["totalCount"]:
            raise RuntimeError("Incomplete commit authorship")
        people.extend(actor["user"] for actor in group["nodes"])
    if len(people) == 1:
        raise RuntimeError("Missing commits")
    if any(not user or not user.get("id") or user["login"] == "ghost"
           or not re.fullmatch(r"[A-Za-z0-9_-]+", user["login"]) for user in people):
        raise RuntimeError("Every author must have a linked GitHub user account")
    return {user["id"]: user["login"] for user in people}


def signed(comments, phrase):
    # A maintainer could have edited someone else's comment. Require an original.
    return {c["author"]["id"]: c for c in comments
            if c["author"] and c["author"].get("id") and not c["isMinimized"]
            and c["lastEditedAt"] is None and c["body"].strip() == phrase}


def check_participants(variables, head, phrase):
    # Use a single GitHub GraphQL ID namespace for the opener, authors and signers.
    opener_id = None
    required, records = {}, {}
    for field in ("commits", "comments"):
        for opener, rows in pages(variables, field, head):
            if not opener or not opener.get("id") or opener_id not in (None, opener["id"]):
                raise RuntimeError("Missing or inconsistent pull request author")
            opener_id = opener["id"]
            if field == "commits":
                required.update(authors(opener, rows))
            else:
                records.update(signed(rows, phrase))
    if not required:
        raise RuntimeError("Missing authors")
    return required, records


def main():
    repo = os.environ["GITHUB_REPOSITORY"]
    owner, name = repo.split("/")
    number = int(os.environ["PR_NUMBER"])
    base = os.environ["GITHUB_API_URL"] + "/repos/" + repo
    pr_url = f"{base}/pulls/{number}"
    pr = api(pr_url)
    if pr["state"] != "open":
        return
    head = pr["head"]["sha"]
    if not re.fullmatch("[0-9a-f]{40}", head):
        raise RuntimeError("Invalid pull request head")

    def status(state, description):
        run = os.environ["GITHUB_RUN_ID"]
        api(f"{base}/statuses/{head}", {
            "context": CONTEXT, "state": state, "description": description,
            "target_url": f"{os.environ['GITHUB_SERVER_URL']}/{repo}/actions/runs/{run}",
        })

    status("pending", "Checking the PR author and all commit authors")
    try:
        phrase = signature()
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as out:
            print(f"### OpenPolis CLA for PR #{number} at `{head}`\n", file=out)
            print("Read CLA.md on the official default branch. To sign, post this exact "
                  f"line in a new PR comment.\n\n```text\n{phrase}\n```\n", file=out)
            variables = {"owner": owner, "repo": name, "number": number}
            required, records = check_participants(variables, head, phrase)
            for uid, login in required.items():
                record = records.get(uid)
                detail = (f"[Signed {record['createdAt']}]({record['url']})" if record
                          else "**Signature required**")
                print(f"- @{login} (GitHub ID `{uid}`) {detail}", file=out)
        if required.keys() - records.keys():
            raise RuntimeError("Missing signatures. See the run summary")
        current = api(pr_url)
        if current["head"]["sha"] != head or current["state"] != "open":
            raise RuntimeError("Pull request changed before publication")
    except Exception:
        status("failure", "CLA incomplete or unverifiable. See the run summary and log")
        raise
    status("success", f"Verified {len(required)} GitHub signature(s) for PR #{number}")


if __name__ == "__main__":
    main()
