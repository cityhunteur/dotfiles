"""Check which directories zw lists as worktrees, and in what order."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZSH = shutil.which("zsh")


@unittest.skipUnless(ZSH, "zsh is required")
class ListTests(unittest.TestCase):
    def test_lists_linked_worktrees_newest_first(self):
        with tempfile.TemporaryDirectory() as tmp:
            root, repos = Path(tmp, "worktrees"), Path(tmp, "repos")

            def worktree(rel, repo, mtime):
                gitdir = repos / repo / ".git" / "worktrees" / Path(rel).name
                (gitdir / "logs").mkdir(parents=True)
                (gitdir / "logs" / "HEAD").touch()
                os.utime(gitdir / "logs" / "HEAD", (mtime, mtime))
                (root / rel).mkdir(parents=True)
                (root / rel / ".git").write_text(f"gitdir: {gitdir}\n")

            worktree("feature/old", "mono", 1000)
            worktree("feature/new", "infra", 3000)
            worktree("scratch/pre/deep", "mono", 2000)
            # Not worktrees: a full clone, and a submodule inside a worktree.
            (root / "clone" / ".git").mkdir(parents=True)
            (root / "feature" / "new" / "sub").mkdir()
            (root / "feature" / "new" / "sub" / ".git").write_text("gitdir: ../x\n")

            out = subprocess.run(
                [ZSH, "-fc", f'ZW_ROOTS=("{root}"); source "$1"; _zw_list',
                 "zsh", str(ROOT / ".config/zsh/zed-worktrees.zsh")],
                text=True, capture_output=True, check=True, timeout=10,
            ).stdout
            self.assertEqual(
                [line.split("\t") for line in out.splitlines()],
                [["3000", "infra", "feature/new", str(root / "feature/new")],
                 ["2000", "mono", "scratch/pre/deep", str(root / "scratch/pre/deep")],
                 ["1000", "mono", "feature/old", str(root / "feature/old")]],
            )


if __name__ == "__main__":
    unittest.main()
