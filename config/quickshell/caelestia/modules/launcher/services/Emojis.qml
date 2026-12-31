pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config

Singleton {
    id: root

    property var all: []
    property bool loaded: false

    function ensureLoaded(): void {
        if (!loaded && !loadProc.running)
            loadProc.running = true;
    }

    function query(search: string): var {
        ensureLoaded();
        const prefix = `${GlobalConfig.launcher.actionPrefix}emoji`;
        let q = (search ?? "");
        if (q.startsWith(prefix))
            q = q.slice(prefix.length);
        q = q.trim().toLowerCase();

        if (q.length === 0)
            return all.slice(0, 80);

        const terms = q.split(/\s+/);
        const exact = [];
        const partial = [];
        for (let i = 0; i < all.length; i++) {
            const it = all[i];
            const hay = it.hay;
            let matched = true;
            for (let t = 0; t < terms.length; t++) {
                if (!hay.includes(terms[t])) {
                    matched = false;
                    break;
                }
            }
            if (matched) {
                if (it.nameLower.startsWith(q))
                    exact.push(it);
                else
                    partial.push(it);
                if (exact.length + partial.length >= 80)
                    break;
            }
        }
        return exact.concat(partial);
    }

    function copy(emoji: string): void {
        if (!emoji)
            return;
        Quickshell.execDetached(["wl-copy", "--", emoji]);
    }

    Process {
        id: loadProc

        command: ["python3", "-c", `
import json, re

SKIN_TONES = {"1F3FB", "1F3FC", "1F3FD", "1F3FE", "1F3FF"}
out = []
group = ""
try:
    with open("/usr/share/unicode/emoji/emoji-test.txt", "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line.startswith("# group:"):
                group = line.split(":", 1)[1].strip()
                continue
            if not line or line.startswith("#") or "; fully-qualified" not in line:
                continue
            left, right = line.split("#", 1)
            cps = left.split(";", 1)[0].strip().split()
            if any(cp in SKIN_TONES for cp in cps):
                continue
            m = re.match(r"^(\\S+)\\s+E[0-9.]+\\s+(.+)$", right.strip())
            if not m:
                continue
            emoji, name = m.group(1), m.group(2).strip()
            out.append({
                "emoji": emoji,
                "name": name,
                "group": group,
                "nameLower": name.lower(),
                "hay": f"{name} {group} {emoji}".lower(),
            })
except OSError:
    pass
print(json.dumps(out, ensure_ascii=False))
`]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (Array.isArray(data)) {
                        root.all = data;
                        root.loaded = true;
                    }
                } catch (e) {
                }
            }
        }
    }
}
