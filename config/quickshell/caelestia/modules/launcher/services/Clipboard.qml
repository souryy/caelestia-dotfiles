pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string helper: "/home/soury/.local/bin/caelestia-clipboard"
    property bool active: false
    property var all: []

    readonly property int pinnedCount: {
        let n = 0;
        for (let i = 0; i < all.length; i++)
            if (all[i].pinned)
                n++;
        return n;
    }

    readonly property int unpinnedCount: all.length - pinnedCount

    function _runListCmd(args: list<string>): void {
        if (listProc.running)
            listProc.running = false;
        listProc.command = [helper, ...args];
        listProc.running = true;
    }

    function reload(): void {
        _runListCmd(["list"]);
    }

    function query(search: string): var {
        const q = (search ?? "").trim().toLowerCase();
        if (q.length === 0)
            return all;
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const it = all[i];
            const hay = `${it.preview ?? ""} ${it.subtext ?? ""}`.toLowerCase();
            if (hay.includes(q))
                out.push(it);
        }
        return out;
    }

    function copy(item: var): void {
        if (!item)
            return;
        Quickshell.execDetached([helper, "copy", item.pinId ?? "", item.rawB64 ?? ""]);
    }

    function togglePin(item: var): void {
        if (!item)
            return;
        if (item.pinned)
            _runListCmd(["unpin", item.pinId ?? ""]);
        else
            _runListCmd(["pin", item.rawB64 ?? ""]);
    }

    function remove(item: var): void {
        if (!item)
            return;
        _runListCmd(["delete", item.pinId ?? "", item.rawB64 ?? ""]);
    }

    function clearUnpinned(): void {
        _runListCmd(["clear-unpinned"]);
    }

    function clearPins(): void {
        _runListCmd(["clear-pins"]);
    }

    Process {
        id: listProc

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
