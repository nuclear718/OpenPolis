"""Offline tests. Run from the repository root with python3 .github/scripts/test_cla.py."""

import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import cla

ALICE = {"login": "alice", "id": "A"}
BOB = {"login": "bob", "id": "B"}
HEAD = "a" * 40


def commit(*users):
    return {"commit": {"authors": {"totalCount": len(users),
                                   "nodes": [{"user": u} for u in users]}}}


def comment(person, **changes):
    return dict({"author": person, "body": cla.signature(), "isMinimized": False,
                 "lastEditedAt": None, "createdAt": "2026-01-01", "url": "https://example.org"},
                **changes)


def page(field, items, count, more=False, opener=ALICE):
    group = {"totalCount": count, "nodes": items,
             "pageInfo": {"endCursor": "next", "hasNextPage": more}}
    pr = {"state": "OPEN", "headRefOid": HEAD, "author": opener, field: group}
    return {"data": {"repository": {"pullRequest": pr}}}


class Check(unittest.TestCase):
    def test_published_signature(self):
        phrase = cla.signature()
        self.assertIn(phrase, Path("docs/CLA-CHECK.md").read_text(encoding="utf-8").splitlines())
        self.assertRegex(phrase, r"SHA-256 [a-f0-9]{64}\)")

    def test_all_authors(self):
        self.assertEqual(cla.authors(ALICE, [commit(BOB, ALICE), commit(BOB)]),
                         {"A": "alice", "B": "bob"})

    def test_reject_incomplete_authorship(self):
        partial = commit(ALICE)
        partial["commit"]["authors"]["totalCount"] = 2
        for commits in ([], [partial], [commit(None)], [commit(ALICE, None)], [commit({})]):
            with self.assertRaises(RuntimeError):
                cla.authors(ALICE, commits)

    def test_original_exact_comment_required(self):
        phrase = cla.signature()
        for invalid in ({"body": "> " + phrase}, {"body": phrase + " except..."}, {"body": ""},
                        {"body": phrase.replace("v1.0", "v0.9")}, {"isMinimized": True},
                        {"body": phrase.replace("SHA-256 ", "SHA-256 stale")},
                        {"lastEditedAt": "2026-12-01"}, {"author": None}):
            self.assertFalse(cla.signed([comment(ALICE, **invalid)], phrase))

    def run_gate(self, comments, expect_success=False, head=HEAD, opener=ALICE):
        pr = {"state": "open", "head": {"sha": HEAD}}
        responses = [pr, None, page("commits", [commit(BOB)], 1, opener=opener), *comments]
        if expect_success or head != HEAD:
            responses.append(dict(pr, head={"sha": head}))
        responses.append(None)
        with tempfile.TemporaryDirectory() as temp:
            env = {"PR_NUMBER": "7", "GITHUB_REPOSITORY": "owner/game", "GITHUB_API_URL": "rest",
                   "GITHUB_SERVER_URL": "server", "GITHUB_GRAPHQL_URL": "graphql",
                   "GITHUB_RUN_ID": "12", "GITHUB_STEP_SUMMARY": temp + "/summary"}
            with patch.dict(os.environ, env), patch.object(cla, "api", side_effect=responses) as api:
                if expect_success:
                    cla.main()
                else:
                    with self.assertRaises(RuntimeError):
                        cla.main()
            calls = [c.args for c in api.call_args_list if "/statuses/" in c.args[0]]
            self.assertEqual([url for url, _ in calls], ["rest/repos/owner/game/statuses/" + HEAD] * 2)
            self.assertEqual([v["context"] for _, v in calls], ["OpenPolis CLA"] * 2)
            return [v["state"] for _, v in calls]

    def test_verified_across_pages(self):
        pages = [page("comments", [comment(ALICE)], 2, True), page("comments", [comment(BOB)], 2)]
        self.assertEqual(self.run_gate(pages, expect_success=True), ["pending", "success"])

    def test_opener_must_be_identifiable_consistent_and_signed(self):
        for missing in (None, {}):
            self.assertEqual(self.run_gate([], opener=missing), ["pending", "failure"])
        changed = page("comments", [comment(ALICE), comment(BOB)], 2, opener=BOB)
        self.assertEqual(self.run_gate([changed]), ["pending", "failure"])
        unsigned = page("comments", [comment(BOB)], 1)
        self.assertEqual(self.run_gate([unsigned]), ["pending", "failure"])

    def test_wrong_account_and_incomplete_data(self):
        wrong = comment(dict(BOB, id="someone-else"))
        for data in (page("comments", [comment(ALICE), wrong], 2),
                     page("comments", [comment(ALICE)], 2), {"errors": ["incomplete"]}):
            self.assertEqual(self.run_gate([data]), ["pending", "failure"])

    def test_edited_and_stale_signatures_fail_the_gate(self):
        phrase = cla.signature()
        digest = phrase.split("SHA-256 ")[1][:64]
        for invalid in (comment(BOB, lastEditedAt="2026-12-01"),
                        comment(BOB, body=phrase.replace(digest, "0" * 64))):
            comments = page("comments", [comment(ALICE), invalid], 2)
            self.assertEqual(self.run_gate([comments]), ["pending", "failure"])

    def test_head_changed(self):
        page_one = page("comments", [comment(ALICE), comment(BOB)], 2)
        self.assertEqual(self.run_gate([page_one], head="b" * 40), ["pending", "failure"])


if __name__ == "__main__":
    unittest.main()
