#define _GNU_SOURCE
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>

#include "virtual-keyboard-unstable-v1-client-protocol.h"

static struct wl_seat *g_seat = NULL;
static struct zwp_virtual_keyboard_manager_v1 *g_vk_mgr = NULL;

static void registry_global(void *data, struct wl_registry *reg, uint32_t name,
                            const char *iface, uint32_t ver) {
    (void)data;
    if (strcmp(iface, wl_seat_interface.name) == 0 && !g_seat) {
        g_seat = wl_registry_bind(reg, name, &wl_seat_interface, ver < 7 ? ver : 7);
    } else if (strcmp(iface, zwp_virtual_keyboard_manager_v1_interface.name) == 0 && !g_vk_mgr) {
        g_vk_mgr = wl_registry_bind(reg, name, &zwp_virtual_keyboard_manager_v1_interface, 1);
    }
}

static void registry_global_remove(void *data, struct wl_registry *reg, uint32_t name) {
    (void)data; (void)reg; (void)name;
}

static const struct wl_registry_listener reg_listener = {
    .global = registry_global,
    .global_remove = registry_global_remove,
};

static const char KEYMAP[] =
    "xkb_keymap {\n"
    "  xkb_keycodes \"(unnamed)\" {\n"
    "    minimum = 8;\n"
    "    maximum = 255;\n"
    "    <AE02> = 11;\n"
    "  };\n"
    "  xkb_types \"(unnamed)\" {\n"
    "    virtual_modifiers none;\n"
    "    type \"ONE_LEVEL\" {\n"
    "      modifiers = none;\n"
    "      level_name[Level1] = \"Any\";\n"
    "    };\n"
    "  };\n"
    "  xkb_compatibility \"(unnamed)\" {\n"
    "    interpret Any+AnyOf(all) { action = NoAction(); };\n"
    "  };\n"
    "  xkb_symbols \"(unnamed)\" {\n"
    "    key <AE02> { [ U200C ] };\n"
    "  };\n"
    "};\n";

static int get_hypr_socket_path(char *out, size_t out_sz) {
    const char *rt = getenv("XDG_RUNTIME_DIR");
    const char *sig = getenv("HYPRLAND_INSTANCE_SIGNATURE");
    if (!rt) return -1;
    if (sig && sig[0]) {
        snprintf(out, out_sz, "%s/hypr/%s/.socket.sock", rt, sig);
        return 0;
    }
    char dir_path[512];
    snprintf(dir_path, sizeof(dir_path), "%s/hypr", rt);
    DIR *d = opendir(dir_path);
    if (!d) return -1;
    struct dirent *ent;
    while ((ent = readdir(d)) != NULL) {
        if (ent->d_name[0] == '.') continue;
        int n = snprintf(out, out_sz, "%s/hypr/%.128s/.socket.sock", rt, ent->d_name);
        if (n > 0 && (size_t)n < out_sz && access(out, F_OK) == 0) {
            closedir(d);
            return 0;
        }
    }
    closedir(d);
    return -1;
}

static char *hypr_ipc(const char *sock_path, const char *cmd) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return NULL;

    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    snprintf(addr.sun_path, sizeof(addr.sun_path), "%s", sock_path);

    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        close(fd);
        return NULL;
    }

    size_t cmd_len = strlen(cmd);
    if (write(fd, cmd, cmd_len) != (ssize_t)cmd_len) {
        close(fd);
        return NULL;
    }

    size_t cap = 16384, len = 0;
    char *buf = malloc(cap);
    if (!buf) {
        close(fd);
        return NULL;
    }
    for (;;) {
        if (len + 4096 > cap) {
            cap *= 2;
            char *nb = realloc(buf, cap);
            if (!nb) {
                free(buf);
                close(fd);
                return NULL;
            }
            buf = nb;
        }
        ssize_t n = read(fd, buf + len, cap - len - 1);
        if (n <= 0) break;
        len += (size_t)n;
    }
    buf[len] = '\0';
    close(fd);
    return buf;
}

static int is_ignored_kbd(const char *name) {
    static const char *ignored[] = {
        "video-bus",
        "power-button",
        "sleep-button",
        "acer-wmi-hotkeys",
        "acer-wireless-radio-control",
        "hl-virtual-keyboard",
        NULL
    };
    for (int i = 0; ignored[i]; i++) {
        if (strncmp(name, ignored[i], strlen(ignored[i])) == 0)
            return 1;
    }
    return 0;
}

static int find_persian_kbd(const char *json, char *active_kbd, size_t sz) {
    const char *p = strstr(json, "\"keyboards\"");
    if (!p) return 0;
    const char *end = strstr(p, "\"tablets\"");
    if (!end) end = json + strlen(json);

    while (p < end) {
        const char *name_k = strstr(p, "\"name\": \"");
        if (!name_k || name_k >= end) break;
        name_k += 9;
        const char *name_end = strchr(name_k, '"');
        if (!name_end || name_end >= end) break;

        char kname[128];
        size_t nlen = (size_t)(name_end - name_k);
        if (nlen >= sizeof(kname)) nlen = sizeof(kname) - 1;
        memcpy(kname, name_k, nlen);
        kname[nlen] = '\0';

        const char *km_k = strstr(name_end, "\"active_keymap\": \"");
        if (!km_k || km_k >= end) break;
        km_k += 18;
        const char *km_end = strchr(km_k, '"');
        if (!km_end || km_end >= end) break;

        if (!is_ignored_kbd(kname) &&
            (size_t)(km_end - km_k) == 7 &&
            memcmp(km_k, "Persian", 7) == 0) {
            snprintf(active_kbd, sz, "%s", kname);
            return 1;
        }
        p = km_end + 1;
    }
    return 0;
}

static int ctrl_held_on_fd(int fd) {
    unsigned char keys[96];
    memset(keys, 0, sizeof(keys));
    if (ioctl(fd, EVIOCGKEY(sizeof(keys)), keys) < 0)
        return 0;
    return ((keys[KEY_LEFTCTRL >> 3] & (1 << (KEY_LEFTCTRL & 7))) ||
            (keys[KEY_RIGHTCTRL >> 3] & (1 << (KEY_RIGHTCTRL & 7))));
}

static void slugify(const char *in, char *out, size_t sz) {
    size_t j = 0;
    int prev_dash = 1;
    for (size_t i = 0; in[i] && j + 1 < sz; i++) {
        unsigned char c = (unsigned char)in[i];
        if (c >= 'A' && c <= 'Z') c = (unsigned char)(c - 'A' + 'a');
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
            out[j++] = (char)c;
            prev_dash = 0;
        } else if (!prev_dash) {
            out[j++] = '-';
            prev_dash = 1;
        }
    }
    while (j > 0 && out[j - 1] == '-') j--;
    out[j] = '\0';
}

static int open_matching_kbds(const char *active_kbd, int *fds, int max_fds) {
    int nfds = 0;
    DIR *d = opendir("/sys/class/input");
    if (!d) return 0;

    struct dirent *ent;
    while ((ent = readdir(d)) != NULL && nfds < max_fds) {
        if (strncmp(ent->d_name, "event", 5) != 0) continue;
        char sys_path[128];
        snprintf(sys_path, sizeof(sys_path), "/sys/class/input/%.32s/device/name", ent->d_name);
        FILE *f = fopen(sys_path, "r");
        if (!f) continue;
        char raw_name[128] = {0};
        if (!fgets(raw_name, sizeof(raw_name), f)) {
            fclose(f);
            continue;
        }
        fclose(f);
        char slug[128];
        slugify(raw_name, slug, sizeof(slug));
        if (strcmp(slug, active_kbd) != 0) continue;

        char dev_path[64];
        snprintf(dev_path, sizeof(dev_path), "/dev/input/%.32s", ent->d_name);
        int fd = open(dev_path, O_RDONLY | O_NONBLOCK);
        if (fd >= 0)
            fds[nfds++] = fd;
    }
    closedir(d);
    return nfds;
}

static void wait_ctrl_release(const int *fds, int nfds) {
    if (nfds == 0) return;

    // Poll every 1ms until Ctrl is released (max 400ms)
    for (int i = 0; i < 400; i++) {
        int any = 0;
        for (int j = 0; j < nfds; j++) {
            if (ctrl_held_on_fd(fds[j])) {
                any = 1;
                break;
            }
        }
        if (!any) break;
        usleep(1000);
    }
}

static int send_zwnj_wayland(void) {
    struct wl_display *dpy = wl_display_connect(NULL);
    if (!dpy) return -1;

    struct wl_registry *reg = wl_display_get_registry(dpy);
    wl_registry_add_listener(reg, &reg_listener, NULL);
    wl_display_roundtrip(dpy);

    if (!g_seat || !g_vk_mgr) {
        wl_display_disconnect(dpy);
        return -1;
    }

    struct zwp_virtual_keyboard_v1 *vk =
        zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(g_vk_mgr, g_seat);

    size_t len = sizeof(KEYMAP);
    int fd = memfd_create("zwnj-keymap", MFD_CLOEXEC);
    if (fd < 0) return -1;
    if (write(fd, KEYMAP, len) != (ssize_t)len) {
        close(fd);
        return -1;
    }

    zwp_virtual_keyboard_v1_keymap(vk, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, (uint32_t)len);
    close(fd);

    zwp_virtual_keyboard_v1_modifiers(vk, 0, 0, 0, 0);
    zwp_virtual_keyboard_v1_key(vk, 0, 3, WL_KEYBOARD_KEY_STATE_PRESSED);
    wl_display_roundtrip(dpy);
    usleep(2000);
    zwp_virtual_keyboard_v1_key(vk, 2, 3, WL_KEYBOARD_KEY_STATE_RELEASED);
    wl_display_roundtrip(dpy);

    zwp_virtual_keyboard_v1_destroy(vk);
    wl_display_roundtrip(dpy);

    zwp_virtual_keyboard_manager_v1_destroy(g_vk_mgr);
    wl_seat_destroy(g_seat);
    wl_registry_destroy(reg);
    wl_display_disconnect(dpy);
    return 0;
}

int main(void) {
    char sock_path[512];
    if (get_hypr_socket_path(sock_path, sizeof(sock_path)) < 0)
        return 1;

    char *devices = hypr_ipc(sock_path, "j/devices");
    if (!devices) return 1;

    char active_kbd[128] = "current";
    int is_persian = find_persian_kbd(devices, active_kbd, sizeof(active_kbd));
    free(devices);

    if (!is_persian) {
        char *r = hypr_ipc(sock_path, "dispatch hl.dsp.send_shortcut({ mods = \"CTRL SHIFT\", key = \"2\" })");
        free(r);
        return 0;
    }

    int kbd_fds[8];
    int n_kbd_fds = open_matching_kbds(active_kbd, kbd_fds, 8);
    wait_ctrl_release(kbd_fds, n_kbd_fds);
    send_zwnj_wayland();

    char batch[512];
    snprintf(batch, sizeof(batch),
             "[[BATCH]]switchxkblayout %s 0 ; switchxkblayout %s 1 ; "
             "switchxkblayout current 0 ; switchxkblayout current 1",
             active_kbd, active_kbd);
    char *r = hypr_ipc(sock_path, batch);
    free(r);

    for (int i = 0; i < n_kbd_fds; i++)
        close(kbd_fds[i]);
    return 0;
}
