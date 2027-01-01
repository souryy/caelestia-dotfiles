pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    function english(text: string): string {
        // Unshifted physical keys in config/xkb/symbols/ir.
        const fa = "ضصثقفغعهخحجچشسیبلاتنمکگپظطزرذدئو۰۱۲۳۴۵۶۷۸۹يك";
        const en = "qwertyuiop[]asdfghjkl;'\\zxcvbnm,0123456789d;";
        return text.replace(/[\u0600-\u06ff]/g, ch => {
            const index = fa.indexOf(ch);
            return index < 0 ? ch : en[index];
        });
    }

    function query(text: string, search: var): var {
        const direct = search(text);
        const alternate = english(text);
        if (alternate === text)
            return direct;
        return [...new Set([...direct, ...search(alternate)])];
    }

    function apps(text: string): var {
        const results = query(text, q => Apps.search(q));
        const prefix = english(text).trim().toLowerCase();
        if (!/^[a-z0-9][a-z0-9+._-]*$/.test(prefix))
            return results;

        // Keep launchable apps first. Only suggest packages from the local sync database.
        const matches = [];
        for (const name of packages) {
            if (name.startsWith(prefix))
                matches.push(name);
            if (matches.length === 6)
                break;
        }
        return results.concat(matches.map(name => ({
            name, packageName: name, icon: "package-x-generic",
            comment: "Arch Linux · Not installed · View package"
        })));
    }

    function activate(item: var): void {
        if (item.packageName)
            Qt.openUrlExternally("https://archlinux.org/packages/?q=" + encodeURIComponent(item.packageName));
        else
            Apps.launch(item);
    }

    property var packages: []
    Process {
        command: ["env", "LC_ALL=C", "pacman", "-Sl"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const names = new Set();
                for (const line of text.split("\n")) {
                    const fields = line.split(" ");
                    if (fields.length === 3)
                        names.add(fields[1]);
                }
                root.packages = [...names].sort((a, b) => a.length - b.length || a.localeCompare(b));
            }
        }
    }
}
