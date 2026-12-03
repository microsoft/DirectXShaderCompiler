#!/usr/bin/env python3
"""Moves external submodules to their latest upstream commit with green CI and
opens a pull request, or refreshes the one already open."""

import argparse
import json
import subprocess
from dataclasses import dataclass

PASSING_CHECK_CONCLUSIONS = {"success", "neutral", "skipped"}


@dataclass
class SubmoduleUpdate:
    name: str
    new_sha: str
    compare_url: str
    commit_count: int
    subjects: list[str]

    def describe(self):
        return f"* [{self.name}]({self.compare_url}) ({self.commit_count} commits)"


def run(*args):
    return subprocess.check_output(args, encoding="utf-8").strip()


def gh_api(path):
    return json.loads(run("gh", "api", path))


def github_repo(url):
    return url.removeprefix("https://github.com/").removesuffix(".git")


def is_green(repo, sha):
    check_runs = gh_api(f"repos/{repo}/commits/{sha}/check-runs?per_page=100")
    statuses = gh_api(f"repos/{repo}/commits/{sha}/status")
    checks_passed = all(
        check["conclusion"] in PASSING_CHECK_CONCLUSIONS
        for check in check_runs["check_runs"]
    )
    statuses_passed = all(
        status["state"] == "success" for status in statuses["statuses"]
    )
    has_ci = check_runs["total_count"] + statuses["total_count"] > 0
    return has_ci and checks_passed and statuses_passed


def submodule_repo(path):
    url = run("git", "config", "-f", ".gitmodules", "--get", f"submodule.{path}.url")
    return github_repo(url)


def update_submodule(path, upstream_branch):
    repo = submodule_repo(path)
    old_sha = run("git", "rev-parse", f"HEAD:{path}")
    new_sha = gh_api(f"repos/{repo}/commits/{upstream_branch}")["sha"]

    if old_sha == new_sha:
        print(f"{path} is up to date at {old_sha}.")
        return False
    if not is_green(repo, new_sha):
        print(f"Skipping {path}: CI for {repo}@{new_sha} is not green.")
        return False

    run("git", "update-index", "--cacheinfo", f"160000,{new_sha},{path}")
    return True


def describe_update(path, base_sha):
    """Describes the change to `path` between `base_sha` and the index."""
    old_sha = run("git", "rev-parse", f"{base_sha}:{path}")
    new_sha = run("git", "rev-parse", f":{path}")
    if old_sha == new_sha:
        return None

    comparison = gh_api(f"repos/{submodule_repo(path)}/compare/{old_sha}...{new_sha}")
    return SubmoduleUpdate(
        name=path.split("/")[-1],
        new_sha=new_sha,
        compare_url=comparison["html_url"],
        commit_count=comparison["total_commits"],
        subjects=[
            c["commit"]["message"].splitlines()[0] for c in comparison["commits"]
        ],
    )


def find_open_pull_request(repo, update_branch):
    owner = repo.split("/")[0]
    open_prs = gh_api(f"repos/{repo}/pulls?state=open&head={owner}:{update_branch}")
    return open_prs[0]["number"] if open_prs else None


def open_or_refresh_pull_request(repo, base_branch, update_branch, title, body):
    pr_number = find_open_pull_request(repo, update_branch)
    pr_fields = ["--repo", repo, "--title", title, "--body", body]
    if pr_number is not None:
        print(run("gh", "pr", "edit", str(pr_number), *pr_fields))
    else:
        branches = ["--base", base_branch, "--head", update_branch]
        print(run("gh", "pr", "create", *branches, *pr_fields))


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default="microsoft/DirectXShaderCompiler")
    parser.add_argument("--base-branch", default="main")
    parser.add_argument("--update-branch", default="automation/update-submodules")
    parser.add_argument("--upstream-branch", default="main")
    parser.add_argument(
        "--submodules",
        nargs="+",
        default=[
            "external/DirectX-Headers",
            "external/SPIRV-Headers",
            "external/SPIRV-Tools",
        ],
    )
    return parser.parse_args()


def main():
    args = parse_args()
    run("git", "fetch", "origin", args.base_branch)
    base_sha = run("git", "rev-parse", "FETCH_HEAD")
    update_ref = f"refs/heads/{args.update_branch}"
    remote_branch = run("git", "ls-remote", "origin", update_ref).split()
    remote_branch_sha = remote_branch[0] if remote_branch else None
    # Keep adding to the branch while its PR is open. Otherwise any existing
    # branch is left over from a closed or merged PR and is based on an old
    # main, so start again from the current main.
    has_open_pr = find_open_pull_request(args.repo, args.update_branch) is not None
    if has_open_pr and remote_branch_sha:
        run("git", "fetch", "--depth=1", "origin", args.update_branch)
        run("git", "checkout", "-B", args.update_branch, "FETCH_HEAD")
    else:
        run("git", "checkout", "-B", args.update_branch, base_sha)

    bumped = [update_submodule(path, args.upstream_branch) for path in args.submodules]
    updates = [
        update
        for path in args.submodules
        if (update := describe_update(path, base_sha))
    ]
    if not updates:
        print("No submodule updates to propose.")
        return

    title = "Update submodules: " + ", ".join(
        f"{update.name} to {update.new_sha[:8]}" for update in updates
    )
    body = "\n".join(update.describe() for update in updates)

    if any(bumped):
        run("git", "commit", "-m", title, "-m", body)
        push = ["git", "push", "origin", f"HEAD:{update_ref}"]
        if remote_branch_sha and not has_open_pr:
            push.append(f"--force-with-lease={update_ref}:{remote_branch_sha}")
        run(*push)
    else:
        # Only reachable with an open PR: otherwise the branch starts from main,
        # so any update must have been bumped above.
        assert has_open_pr
        print("No new submodule updates; refreshing the pull request.")
    open_or_refresh_pull_request(
        args.repo, args.base_branch, args.update_branch, title, body
    )


if __name__ == "__main__":
    main()
