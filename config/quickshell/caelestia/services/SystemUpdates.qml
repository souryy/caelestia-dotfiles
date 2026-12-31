pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.I18n

Singleton {
    id: root

    readonly property string cachePath: "/home/soury/.cache/caelestia/system-updates-cache.json"
    readonly property int staleAfterMs: 10 * 60 * 1000

    property bool checking: false
    property bool updating: false
    property string updatingTarget: ""
    property var repoUpdates: []
    property var aurUpdates: []
    property double totalRepoDownloadBytes: 0
    readonly property int totalCount: repoUpdates.length + aurUpdates.length

    property double lastCheckedMs: 0
    property var lastChecked: null
    property double nowMs: Date.now()
    property bool cacheLoaded: false
    readonly property bool isStale: lastCheckedMs <= 0 || (nowMs - lastCheckedMs) > staleAfterMs
    property string error: ""

    function formatSize(bytes: real): string {
        if (!bytes || bytes <= 0)
            return "";
        const units = ["B", "KiB", "MiB", "GiB"];
        let v = bytes;
        let idx = 0;
        while (v >= 1024 && idx < units.length - 1) {
            v /= 1024;
            idx++;
        }
        return `${v >= 100 || idx === 0 ? Math.round(v) : v.toFixed(1)} ${units[idx]}`;
    }

    function checkIfNeverChecked(): void {
        nowMs = Date.now();
        if (lastCheckedMs <= 0)
            check(true);
    }

    function check(force: bool): void {
        if (checking)
            return;
        nowMs = Date.now();
        if (!force && !isStale)
            return;

        checking = true;
        error = "";
        checkProc.running = true;
    }

    function _saveCache(): void {
        const payload = JSON.stringify({
            repoUpdates: repoUpdates,
            aurUpdates: aurUpdates,
            totalRepoDownloadBytes: totalRepoDownloadBytes,
            lastCheckedMs: lastCheckedMs
        });
        saveCacheProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$2\")\" && printf '%s' \"$1\" > \"$2\"", "--", payload, cachePath];
        saveCacheProc.running = true;
    }

    function _launchUpdater(title: string, target: string, shellCmd: string): void {
        if (updating)
            return;
        updating = true;
        updatingTarget = target;
        const wrapped = `${shellCmd}; rc=$?; echo ""; if [ $rc -eq 0 ]; then echo "Done! Closing..."; sleep 1.5; else echo "Exited with code $rc. Press Enter to close..."; read -r _; fi`;
        updateProc.command = ["foot", "--app-id", "caelestia-updater", "--title", title, "sh", "-c", wrapped];
        updateProc.running = true;
    }

    function updateAll(): void {
        _launchUpdater("System Update (All)", "__all__", "/home/soury/.local/bin/yay -Syu");
    }

    function updateAllRepo(): void {
        _launchUpdater("System Update (Official)", "__repo__", "sudo pacman -Syu");
    }

    function updateAllAur(): void {
        _launchUpdater("System Update (AUR)", "__aur__", "/home/soury/.local/bin/yay -Sua");
    }

    function updatePackage(pkgName: string, source: string): void {
        if (!pkgName || !/^[a-zA-Z0-9@._+-]+$/.test(pkgName))
            return;
        if (source === "aur") {
            _launchUpdater(`Update ${pkgName} (AUR)`, pkgName, `/home/soury/.local/bin/yay -S --needed -- '${pkgName}'`);
        } else {
            _launchUpdater(`Update ${pkgName}`, pkgName, `sudo pacman -Sy --needed -- '${pkgName}'`);
        }
    }

    Process {
        id: checkProc

        property string outText: ""

        command: ["python3", "-c", `
import json, os, re, shutil, subprocess

SIZE_UNITS = {"B": 1, "KiB": 1024, "MiB": 1024**2, "GiB": 1024**3, "TiB": 1024**4}

def parse_size(s):
    m = re.match(r"([0-9.]+)\\s*([A-Za-z]+)", (s or "").strip())
    if not m:
        return 0.0
    return float(m.group(1)) * SIZE_UNITS.get(m.group(2), 1)

def parse_pacman_info(output):
    info = {}
    cur = None
    pending_repo = ""
    for line in output.splitlines():
        if not line.strip():
            cur = None
            pending_repo = ""
            continue
        if ":" in line and not line.startswith(" "):
            k, v = line.split(":", 1)
            k, v = k.strip(), v.strip()
            if k == "Repository":
                pending_repo = v
            elif k == "Name":
                cur = v
                info[cur] = {"Repository": pending_repo} if pending_repo else {}
            elif cur is not None and k in ("Description", "Download Size", "Installed Size"):
                info[cur][k] = v
    return info

def parse_desktop_file(path):
    in_entry = False
    name = ""
    icon = ""
    no_display = False
    hidden = False
    entry_type = ""
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            for raw in f:
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("["):
                    in_entry = (line == "[Desktop Entry]")
                    continue
                if not in_entry or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                k, v = k.strip(), v.strip()
                if k == "Name" and not name:
                    name = v
                elif k == "Icon" and not icon:
                    icon = v
                elif k == "Type":
                    entry_type = v
                elif k == "NoDisplay" and v.lower() == "true":
                    no_display = True
                elif k == "Hidden" and v.lower() == "true":
                    hidden = True
    except OSError:
        return None
    if no_display or hidden or (entry_type and entry_type != "Application"):
        return None
    if not name and not icon:
        return None
    return {"appName": name, "iconName": icon}

def detect_desktop_apps(pkg_names):
    apps = {}
    if not pkg_names:
        return apps
    p = subprocess.run(["pacman", "-Ql", "--"] + pkg_names, capture_output=True, text=True)
    if p.returncode != 0:
        return apps
    candidates = {}
    for line in p.stdout.splitlines():
        parts = line.split(" ", 1)
        if len(parts) != 2:
            continue
        pkg, path = parts[0].strip(), parts[1].strip()
        if path.startswith("/usr/share/applications/") and path.endswith(".desktop"):
            candidates.setdefault(pkg, []).append(path)
    for pkg, paths in candidates.items():
        for path in sorted(paths):
            parsed = parse_desktop_file(path)
            if parsed:
                apps[pkg] = parsed
                break
    return apps

def parse_updates(text, source):
    items = []
    for line in text.splitlines():
        m = re.match(r"^(\\S+)\\s+(\\S+)\\s+->\\s+(\\S+)(?:\\s+\\[([^\\]]+)\\])?", line.strip())
        if m:
            items.append({
                "name": m.group(1),
                "oldVersion": m.group(2),
                "newVersion": m.group(3),
                "source": source,
                "repo": "",
                "description": "",
                "downloadBytes": 0.0,
                "downloadSize": "",
                "installedSize": "",
                "isApp": False,
                "appName": "",
                "iconName": "",
            })
    return items

errors = []
repo_items = []
aur_items = []
total_repo_bytes = 0.0

if shutil.which("checkupdates"):
    db_path = os.environ.get("CHECKUPDATES_DB") or f"/tmp/checkup-db-{os.getuid()}"
    p = subprocess.run(["checkupdates"], capture_output=True, text=True)
    if p.returncode == 0:
        repo_items = parse_updates(p.stdout, "repo")
        if repo_items:
            names = [i["name"] for i in repo_items]
            si = subprocess.run(
                ["pacman", "--dbpath", db_path, "-Si", "--"] + names,
                capture_output=True, text=True, env={**os.environ, "LC_ALL": "C"}
            )
            if si.returncode == 0:
                meta = parse_pacman_info(si.stdout)
                for item in repo_items:
                    m = meta.get(item["name"], {})
                    item["repo"] = m.get("Repository", "")
                    item["description"] = m.get("Description", "")
                    dl_str = m.get("Download Size", "")
                    dl_bytes = parse_size(dl_str)
                    item["downloadBytes"] = dl_bytes
                    item["downloadSize"] = dl_str
                    item["installedSize"] = m.get("Installed Size", "")
                    total_repo_bytes += dl_bytes
    elif p.returncode != 2:
        msg = (p.stderr or "").strip()
        errors.append(f"Official check failed: {msg}" if msg else f"Official check failed (exit {p.returncode})")
else:
    errors.append("checkupdates not installed (pacman-contrib)")

yay_bin = "/home/soury/.local/bin/yay" if os.path.exists("/home/soury/.local/bin/yay") else shutil.which("yay")
if yay_bin:
    p = subprocess.run([yay_bin, "--color", "never", "-Qua"], capture_output=True, text=True)
    if p.returncode == 0:
        aur_items = parse_updates(p.stdout, "aur")
        if aur_items:
            names = [i["name"] for i in aur_items]
            qi = subprocess.run(
                ["pacman", "-Qi", "--"] + names,
                capture_output=True, text=True, env={**os.environ, "LC_ALL": "C"}
            )
            if qi.returncode == 0:
                meta = parse_pacman_info(qi.stdout)
                for item in aur_items:
                    m = meta.get(item["name"], {})
                    item["description"] = m.get("Description", "")
                    item["installedSize"] = m.get("Installed Size", "")
    elif p.returncode != 1 or (p.stderr or "").strip():
        msg = (p.stderr or "").strip()
        errors.append(f"AUR check failed: {msg}" if msg else f"AUR check failed (exit {p.returncode})")

all_names = [i["name"] for i in repo_items] + [i["name"] for i in aur_items]
desktop_apps = detect_desktop_apps(all_names)
for item in repo_items + aur_items:
    d = desktop_apps.get(item["name"])
    if d:
        item["isApp"] = True
        item["appName"] = d["appName"]
        item["iconName"] = d["iconName"]

print(json.dumps({
    "repo": repo_items,
    "aur": aur_items,
    "totalRepoDownloadBytes": total_repo_bytes,
    "error": " • ".join(errors),
}))
`]

        stdout: StdioCollector {
            onStreamFinished: checkProc.outText = text
        }

        onExited: () => {
            try {
                const data = JSON.parse(outText || "{}");
                root.repoUpdates = data.repo ?? [];
                root.aurUpdates = data.aur ?? [];
                root.totalRepoDownloadBytes = data.totalRepoDownloadBytes ?? 0;
                root.error = data.error ?? "";
            } catch (e) {
                root.error = Tr.tr("Failed to parse update list");
            }
            outText = "";
            root.nowMs = Date.now();
            root.lastCheckedMs = root.nowMs;
            root.lastChecked = new Date(root.lastCheckedMs);
            root.checking = false;
            root._saveCache();
        }
    }

    FileView {
        id: cacheFile

        path: root.cachePath
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (Array.isArray(data.repoUpdates))
                    root.repoUpdates = data.repoUpdates;
                if (Array.isArray(data.aurUpdates))
                    root.aurUpdates = data.aurUpdates;
                if (typeof data.totalRepoDownloadBytes === "number")
                    root.totalRepoDownloadBytes = data.totalRepoDownloadBytes;
                if (typeof data.lastCheckedMs === "number" && data.lastCheckedMs > 0) {
                    root.lastCheckedMs = data.lastCheckedMs;
                    root.lastChecked = new Date(data.lastCheckedMs);
                }
            } catch (e) {
            }
            root.nowMs = Date.now();
            root.cacheLoaded = true;
        }
        onLoadFailed: {
            root.nowMs = Date.now();
            root.cacheLoaded = true;
        }
    }

    Timer {
        interval: 30 * 1000
        repeat: true
        running: true
        onTriggered: root.nowMs = Date.now()
    }

    Process {
        id: saveCacheProc
    }

    Process {
        id: updateProc

        onExited: () => {
            root.updating = false;
            root.updatingTarget = "";
            root.check(true);
        }
    }
}
