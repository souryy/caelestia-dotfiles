"""Refresh packaged files without mistaking package upgrades for local edits."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def files(root):
    return {p.relative_to(root): p for p in root.rglob("*") if p.is_file()}


def replace(target, source=None, *, link=False, data=None):
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        stage = Path(tmp) / "new"
        if link:
            stage.symlink_to(source)
        elif data is not None:
            stage.write_text(data)
        else:
            shutil.copy2(source, stage)
        stage.replace(target)


def refresh(mode, repo, live, upstream, state, backup):
    if not upstream.is_dir():
        sys.exit(f"Missing {upstream}. Install caelestia-shell first.")
    if live.is_symlink() or live.resolve() in (repo.resolve(), upstream.resolve()):
        sys.exit(f"Expected a separate directory at {live}")
    initialized = state.exists()
    old = json.loads(state.read_text()) if initialized else {}
    package = files(upstream)
    overrides = files(repo)
    current = {str(rel): digest(src) for rel, src in package.items()}
    local = files(live)
    for rel in sorted(package.keys() | overrides.keys() | local.keys() | set(map(Path, old))):
        dst = live / rel
        src = repo / rel
        if any(p.is_symlink() for p in dst.parents if p.is_relative_to(live)):
            sys.exit(f"Refusing to write through a directory symlink: {dst}")
        if dst.is_symlink():
            if rel in overrides and dst.resolve() == src.resolve():
                continue
            if dst.resolve() == src.resolve() and rel not in overrides:
                if rel in package:
                    replace(dst, package[rel])
                else:
                    dst.unlink()
                continue
            if mode == "sync" or rel not in overrides:
                print(f"Skipped symlink: {dst}")
                continue
        key = str(rel)
        previous = old.get(key)
        exists = dst.is_file() and not dst.is_symlink()
        content = digest(dst) if exists else None
        edited = exists and content not in (previous, current.get(key))

        if mode == "install" and rel in overrides:
            if dst.is_symlink() or (exists and content != digest(src)):
                saved = backup / rel
                saved.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(dst, saved, follow_symlinks=False)
                print(f"Backed up {rel} to {saved}")
            replace(dst, src, link=True)
        elif edited:
            if previous is None and rel in package:
                # A pre-existing difference may be an older package version.
                current.pop(key)
                print(f"Preserved unverified local file: {rel}")
                continue
            if mode != "sync" or not initialized:
                print(f"Preserved unverified local file: {rel}")
                continue
            if rel in overrides and digest(src) != content:
                print(f"Conflict, kept both copies: {rel}")
                continue
            if rel not in overrides:
                replace(src, dst)
            replace(dst, src, link=True)
            print(f"Linked local override: {rel}")
        elif rel in overrides:
            replace(dst, src, link=True)
        elif rel in package:
            if content != current[key]:
                replace(dst, package[rel])
        elif exists and content == previous:
            dst.unlink()

    replace(state, data=json.dumps(current, sort_keys=True))


if __name__ == "__main__":
    home = Path.home()
    root = Path(__file__).resolve().parent
    refresh(sys.argv[1], root / "config/quickshell/caelestia",
            home / ".config/quickshell/caelestia", Path("/etc/xdg/quickshell/caelestia"),
            Path(os.getenv("XDG_STATE_HOME") or home / ".local/state") / "caelestia-dotfiles/base.json",
            Path(sys.argv[2]) / ".config/quickshell/caelestia" if len(sys.argv) > 2 else None)
