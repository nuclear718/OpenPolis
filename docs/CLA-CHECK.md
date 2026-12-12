# Signing the OpenPolis CLA

Read [CLA.md](../CLA.md) on the **official default branch**. This is a public electronic signature. Ask [LiberaNt LLC](mailto:contact@liber-ant.com) about employer or ownership questions before submitting. Keep private documents out of GitHub.

If you agree to version 1.0, open your pull request and post this **entire line as a new comment** in the Conversation tab from your own GitHub account. Omit the code fences.

```text
I sign the LiberaNt LLC OpenPolis CLA v1.0 (SHA-256 f28dec0a05a32cbeb3847a9a5b98a0f646906fb93a1797e470f8fc85f24cb5fa) for this pull request.
```

The digest identifies the exact bytes of the official agreement. To check it in a clean checkout of the official default branch, run this from the repository root.

```sh
python3 -c "import hashlib, pathlib; print(hashlib.sha256(pathlib.Path('CLA.md').read_bytes()).hexdigest())"
```

If the digest differs, stop and ask the maintainer to resolve the mismatch. Never sign a different agreement copied from a fork.

## Who signs

The person opening the pull request and every commit author and co-author must sign individually. This includes maintainers. Sign each pull request. One signature covers your revisions to that pull request under the same agreement. The PR description, a review, a checkbox, a quote or an edited comment will not count. To correct a typo, post a fresh comment. Never sign for someone else.

The **OpenPolis CLA** status links to the run summary with the expected line and missing signatures. A new PR comment triggers a recheck. If an author is missing a linked GitHub identity, fix the commit attribution. The check rejects unmapped authors, bot submitters and incomplete author lists. Contact the maintainer about other cases.

## Maintainers

1. Require a pull request and the commit status **OpenPolis CLA** on the default branch, in addition to the game verification check. Select GitHub Actions as the expected source where available. The workflow alone does not restrict merges or direct pushes. Verify the rule with a real unsigned PR and a consenting signer. The verification workflow also runs offline tests for the checker on pushes and PRs.
2. Check that the linked run names **this PR and its current head SHA**. GitHub statuses belong to commits. The same commit can appear in more than one PR. Recheck by posting a new comment before merge, especially after a CLA update or changes to attribution. Do not merge on a missing, failed, stale or mismatched check.
3. Review actual authorship, rights, organizational authorization and all co-authors separately. The checker compares GitHub account IDs against the PR author and GitHub's commit author records, including recognized co-author trailers. It cannot authenticate a legal identity or discover omitted contributors. Review workflow and licensing edits carefully.
4. Preserve the exact agreement, digest, PR number, head and merge SHAs, signer account IDs, original comments, links and timestamps in the company's private records. Comments and Actions logs can change or expire. Correct any disputed record before merge.
5. When revising the CLA, update the version and signing text in the agreement, checker and this guide. Run `python3 .github/scripts/test_cla.py`. Recheck open PRs and obtain fresh signatures.

The [workflow](../.github/workflows/cla.yml) reads the checker and agreement from the trusted default branch. It never checks out contributor code with its status token. See [GitHub's pull request events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#pull_request_target), [commit authors](https://docs.github.com/en/graphql/reference/commits#commit) and [commit statuses](https://docs.github.com/en/rest/commits/statuses).
