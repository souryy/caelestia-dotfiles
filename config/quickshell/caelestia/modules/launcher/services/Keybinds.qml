pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool active: false
    property var all: []

    function reload(): void {
        if (!proc.running)
            proc.running = true;
    }

    function query(search: string): var {
        const q = (search ?? "").trim().toLowerCase();
        if (q.length === 0)
            return all;
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const it = all[i];
            const hay = `${it.desc} ${it.cat} ${it.group} ${it.pretty}`.toLowerCase();
            if (hay.includes(q))
                out.push(it);
        }
        return out;
    }

    Process {
        id: proc
        command: ["/home/soury/.local/bin/hypr-keybinds", "--json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (Array.isArray(data))
                        root.all = data;
                } catch (e) {
                }
            }
        }
    }
}
