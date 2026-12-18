#define _GNU_SOURCE
#include "pointer.h"
#include "keyboard.h"
#include <linux/input-event-codes.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>

static struct zwlr_virtual_pointer_manager_v1 *manager;
static struct zwp_virtual_keyboard_manager_v1 *keyboard_manager;
static struct wl_seat *seat;

static void global(void *data, struct wl_registry *registry, uint32_t name,
                   const char *interface, uint32_t version)
{
    (void)data;
    (void)version;
    if (strcmp(interface, zwlr_virtual_pointer_manager_v1_interface.name) == 0)
        manager = wl_registry_bind(registry, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
    if (strcmp(interface, zwp_virtual_keyboard_manager_v1_interface.name) == 0)
        keyboard_manager = wl_registry_bind(registry, name, &zwp_virtual_keyboard_manager_v1_interface, 1);
    if (strcmp(interface, wl_seat_interface.name) == 0)
        seat = wl_registry_bind(registry, name, &wl_seat_interface, 1);
}

static void removed(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data;
    (void)registry;
    (void)name;
}

struct key_action {
    unsigned long code;
    char kind;
};

static int send_keys(struct wl_display *display, uint32_t ms, struct key_action *actions, int count)
{
    if (!seat || !keyboard_manager)
        return EXIT_FAILURE;
    struct xkb_context *context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (!context)
        return EXIT_FAILURE;
    struct xkb_keymap *keymap = xkb_keymap_new_from_names(context, NULL, XKB_KEYMAP_COMPILE_NO_FLAGS);
    struct xkb_state *state = keymap ? xkb_state_new(keymap) : NULL;
    char *text = keymap ? xkb_keymap_get_as_string(keymap, XKB_KEYMAP_FORMAT_TEXT_V1) : NULL;
    int fd = memfd_create("review-keymap", MFD_CLOEXEC);
    int result = EXIT_FAILURE;
    if (text && state && fd >= 0) {
        size_t size = strlen(text) + 1;
        if (write(fd, text, size) == (ssize_t)size) {
            struct zwp_virtual_keyboard_v1 *keyboard =
                zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboard_manager, seat);
            zwp_virtual_keyboard_v1_keymap(keyboard, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, size);
            for (int i = 0; i < count; ++i) {
                if (actions[i].kind == 'w') {
                    if (wl_display_roundtrip(display) < 0)
                        break;
                    usleep(actions[i].code * 1000);
                    ms += actions[i].code;
                    continue;
                }
                const int down = actions[i].kind == 'd';
                zwp_virtual_keyboard_v1_key(keyboard, ms++, actions[i].code,
                    down ? WL_KEYBOARD_KEY_STATE_PRESSED : WL_KEYBOARD_KEY_STATE_RELEASED);
                xkb_state_update_key(state, actions[i].code + 8, down ? XKB_KEY_DOWN : XKB_KEY_UP);
                zwp_virtual_keyboard_v1_modifiers(keyboard,
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED),
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_LATCHED),
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_LOCKED),
                    xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE));
            }
            result = wl_display_roundtrip(display) < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
            zwp_virtual_keyboard_v1_destroy(keyboard);
            wl_display_roundtrip(display);
        }
    }
    if (fd >= 0)
        close(fd);
    free(text);
    if (state)
        xkb_state_unref(state);
    if (keymap)
        xkb_keymap_unref(keymap);
    xkb_context_unref(context);
    return result;
}

static int send_super_drag(struct wl_display *display, uint32_t ms, unsigned button,
                           unsigned long *coordinates)
{
    if (!seat || !keyboard_manager || !manager)
        return EXIT_FAILURE;
    struct xkb_context *context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    struct xkb_keymap *keymap = context
        ? xkb_keymap_new_from_names(context, NULL, XKB_KEYMAP_COMPILE_NO_FLAGS) : NULL;
    struct xkb_state *state = keymap ? xkb_state_new(keymap) : NULL;
    char *text = keymap ? xkb_keymap_get_as_string(keymap, XKB_KEYMAP_FORMAT_TEXT_V1) : NULL;
    int fd = memfd_create("review-keymap", MFD_CLOEXEC);
    int result = EXIT_FAILURE;
    if (text && state && fd >= 0) {
        size_t size = strlen(text) + 1;
        if (write(fd, text, size) == (ssize_t)size) {
            struct zwp_virtual_keyboard_v1 *keyboard =
                zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboard_manager, seat);
            struct zwlr_virtual_pointer_v1 *pointer =
                zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, NULL);
            zwp_virtual_keyboard_v1_keymap(keyboard, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, size);
            zwp_virtual_keyboard_v1_key(keyboard, ms++, KEY_LEFTMETA, WL_KEYBOARD_KEY_STATE_PRESSED);
            xkb_state_update_key(state, KEY_LEFTMETA + 8, XKB_KEY_DOWN);
            zwp_virtual_keyboard_v1_modifiers(keyboard,
                xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED),
                xkb_state_serialize_mods(state, XKB_STATE_MODS_LATCHED),
                xkb_state_serialize_mods(state, XKB_STATE_MODS_LOCKED),
                xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE));
            if (wl_display_roundtrip(display) >= 0) {
                zwlr_virtual_pointer_v1_motion_absolute(pointer, ms++, coordinates[0], coordinates[1],
                    coordinates[2], coordinates[3]);
                zwlr_virtual_pointer_v1_frame(pointer);
                zwlr_virtual_pointer_v1_button(pointer, ms++, button, WL_POINTER_BUTTON_STATE_PRESSED);
                zwlr_virtual_pointer_v1_frame(pointer);
                zwlr_virtual_pointer_v1_motion_absolute(pointer, ms++, coordinates[4], coordinates[5],
                    coordinates[2], coordinates[3]);
                zwlr_virtual_pointer_v1_frame(pointer);
                zwlr_virtual_pointer_v1_button(pointer, ms++, button, WL_POINTER_BUTTON_STATE_RELEASED);
                zwlr_virtual_pointer_v1_frame(pointer);
                zwp_virtual_keyboard_v1_key(keyboard, ms++, KEY_LEFTMETA, WL_KEYBOARD_KEY_STATE_RELEASED);
                xkb_state_update_key(state, KEY_LEFTMETA + 8, XKB_KEY_UP);
                zwp_virtual_keyboard_v1_modifiers(keyboard,
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED),
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_LATCHED),
                    xkb_state_serialize_mods(state, XKB_STATE_MODS_LOCKED),
                    xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE));
                result = wl_display_roundtrip(display) < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
            }
            zwlr_virtual_pointer_v1_destroy(pointer);
            zwp_virtual_keyboard_v1_destroy(keyboard);
            wl_display_roundtrip(display);
        }
    }
    if (fd >= 0)
        close(fd);
    free(text);
    if (state)
        xkb_state_unref(state);
    if (keymap)
        xkb_keymap_unref(keymap);
    if (context)
        xkb_context_unref(context);
    return result;
}

static int send_region_drag(struct wl_display *display, uint32_t ms, unsigned button,
                            unsigned long *coordinates)
{
    if (!manager)
        return EXIT_FAILURE;
    struct zwlr_virtual_pointer_v1 *pointer =
        zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, NULL);
    if (!pointer)
        return EXIT_FAILURE;
    zwlr_virtual_pointer_v1_motion_absolute(pointer, ms++, coordinates[0], coordinates[1],
        coordinates[2], coordinates[3]);
    zwlr_virtual_pointer_v1_frame(pointer);
    zwlr_virtual_pointer_v1_button(pointer, ms++, button, WL_POINTER_BUTTON_STATE_PRESSED);
    zwlr_virtual_pointer_v1_frame(pointer);
    zwlr_virtual_pointer_v1_motion_absolute(pointer, ms++, coordinates[4], coordinates[5],
        coordinates[2], coordinates[3]);
    zwlr_virtual_pointer_v1_frame(pointer);
    zwlr_virtual_pointer_v1_button(pointer, ms++, button, WL_POINTER_BUTTON_STATE_RELEASED);
    zwlr_virtual_pointer_v1_frame(pointer);
    const int result = wl_display_roundtrip(display) < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
    zwlr_virtual_pointer_v1_destroy(pointer);
    wl_display_roundtrip(display);
    return result;
}

int main(int argc, char **argv)
{
    const char *runtime = getenv("XDG_RUNTIME_DIR");
    const char *display_name = getenv("WAYLAND_DISPLAY");
    const char *review = getenv("AH_REVIEW_RUNTIME");
    const char *expected = getenv("AH_REVIEW_PID");
    char socket[PATH_MAX];
    struct stat info;

    /* Accept only the disposable compositor's local socket. */
    const int sequence = argc >= 3 && argc <= 24 && !strcmp(argv[1], "keys");
    const int click_at = argc == 6 && !strcmp(argv[1], "click");
    const int wheel = argc == 7 && !strcmp(argv[1], "wheel");
    const int drag = argc == 9 && !strcmp(argv[1], "drag") &&
        (!strcmp(argv[2], "left") || !strcmp(argv[2], "right"));
    const int region_drag = argc == 9 && !strcmp(argv[1], "region-drag") &&
        (!strcmp(argv[2], "left") || !strcmp(argv[2], "right"));
    if ((argc != 5 && argc != 2 && !sequence && !click_at && !wheel && !drag && !region_drag) || !review || !expected || !runtime || strcmp(runtime, review) ||
        strncmp(runtime, "/tmp/ah-review.", 15) != 0 || strlen(runtime) != 21 ||
        strchr(runtime + 15, '/') || getenv("WAYLAND_SOCKET") ||
        !display_name || strncmp(display_name, "wayland-", 8) != 0 ||
        strchr(display_name, '/') ||
        snprintf(socket, sizeof socket, "%s/%s", runtime, display_name) >= (int)sizeof socket ||
        lstat(socket, &info) != 0 || !S_ISSOCK(info.st_mode) || info.st_uid != getuid())
        return EXIT_FAILURE;

    /* A motion changes hover and may move a dock. Button actions never
       move it implicitly. The caller must recheck the new target first. */
    const unsigned button = argc == 2 && !strcmp(argv[1], "left") ? BTN_LEFT
        : argc == 2 && !strcmp(argv[1], "right") ? BTN_RIGHT : 0;
    unsigned long coordinates[6] = {0};
    const int coordinate_start = drag || region_drag ? 3 : click_at || wheel ? 2 : 1;
    const int coordinate_count = drag || region_drag ? 6 : click_at || wheel ? 4 : argc - 1;
    for (int i = 0; !button && !sequence && i < coordinate_count; ++i) {
        char *end;
        coordinates[i] = strtoul(argv[coordinate_start + i], &end, 10);
        if (end == argv[coordinate_start + i] || *end != '\0' || coordinates[i] > 32768)
            return EXIT_FAILURE;
    }
    long wheel_delta = 0;
    if (wheel) {
        char *end;
        wheel_delta = strtol(argv[6], &end, 10);
        if (end == argv[6] || *end != '\0' || wheel_delta == 0 || wheel_delta < -1200 || wheel_delta > 1200)
            return EXIT_FAILURE;
    }
    const int absolute_move = !sequence && argc == 5;
    if ((absolute_move || click_at || wheel || drag || region_drag) &&
        (coordinates[2] == 0 || coordinates[3] == 0 || coordinates[0] >= coordinates[2] ||
         coordinates[1] >= coordinates[3]))
        return EXIT_FAILURE;
    if ((drag || region_drag) && (coordinates[4] >= coordinates[2] || coordinates[5] >= coordinates[3]))
        return EXIT_FAILURE;
    struct key_action actions[22];
    int action_count = 0;
    unsigned long total_wait = 0;
    if (sequence) {
        for (int i = 2; i < argc; ++i) {
            const char kind = argv[i][0];
            char *end;
            if (kind != 'u' && kind != 'd' && kind != 'w')
                return EXIT_FAILURE;
            unsigned long code = strtoul(argv[i] + 1, &end, 10);
            if (end == argv[i] + 1 || *end != '\0' || !code ||
                (kind == 'w' ? code > 1800 || (total_wait += code) > 1800 : code > KEY_MAX))
                return EXIT_FAILURE;
            actions[action_count++] = (struct key_action){ code, kind };
        }
    } else if (argc == 2 && !button) {
        if (coordinates[0] > KEY_MAX)
            return EXIT_FAILURE;
        actions[action_count++] = (struct key_action){ coordinates[0], 'd' };
        actions[action_count++] = (struct key_action){ coordinates[0], 'u' };
    }

    struct wl_display *display = wl_display_connect(socket);
    if (!display)
        return EXIT_FAILURE;
    struct ucred owner;
    socklen_t len = sizeof owner;
    if (getsockopt(wl_display_get_fd(display), SOL_SOCKET, SO_PEERCRED, &owner, &len) ||
        owner.uid != getuid() || owner.pid != strtol(expected, NULL, 10)) {
        wl_display_disconnect(display);
        return EXIT_FAILURE;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    const struct wl_registry_listener listener = { global, removed };
    wl_registry_add_listener(registry, &listener, NULL);
    if (wl_display_roundtrip(display) < 0)
        return EXIT_FAILURE;

    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    uint32_t ms = (uint32_t)(now.tv_sec * 1000UL + now.tv_nsec / 1000000);
    if (action_count) {
        int result = send_keys(display, ms, actions, action_count);
        wl_display_disconnect(display);
        return result;
    }
    if (drag || region_drag) {
        const unsigned button = !strcmp(argv[2], "left") ? BTN_LEFT : BTN_RIGHT;
        int result = drag ? send_super_drag(display, ms, button, coordinates)
                          : send_region_drag(display, ms, button, coordinates);
        wl_display_disconnect(display);
        return result;
    }
    if (!manager)
        return EXIT_FAILURE;
    struct zwlr_virtual_pointer_v1 *pointer =
        zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, NULL);
    if (click_at) {
        /* Motion and click share one compositor-owned virtual device; this
           avoids relying on cursor state left by a previous device. */
        zwlr_virtual_pointer_v1_motion_absolute(pointer, ms, coordinates[0], coordinates[1],
            coordinates[2], coordinates[3]);
        zwlr_virtual_pointer_v1_frame(pointer);
        zwlr_virtual_pointer_v1_button(pointer, ms + 1, BTN_LEFT, WL_POINTER_BUTTON_STATE_PRESSED);
        zwlr_virtual_pointer_v1_frame(pointer);
        zwlr_virtual_pointer_v1_button(pointer, ms + 2, BTN_LEFT, WL_POINTER_BUTTON_STATE_RELEASED);
        zwlr_virtual_pointer_v1_frame(pointer);
    } else if (wheel) {
        zwlr_virtual_pointer_v1_motion_absolute(pointer, ms, coordinates[0], coordinates[1],
            coordinates[2], coordinates[3]);
        zwlr_virtual_pointer_v1_frame(pointer);
        zwlr_virtual_pointer_v1_axis_source(pointer, WL_POINTER_AXIS_SOURCE_WHEEL);
        zwlr_virtual_pointer_v1_axis(pointer, ms + 1, WL_POINTER_AXIS_VERTICAL_SCROLL,
            wl_fixed_from_int((int)wheel_delta));
        zwlr_virtual_pointer_v1_frame(pointer);
    } else if (button) {
        zwlr_virtual_pointer_v1_button(pointer, ms, button, WL_POINTER_BUTTON_STATE_PRESSED);
        zwlr_virtual_pointer_v1_frame(pointer);
        zwlr_virtual_pointer_v1_button(pointer, ms + 1, button, WL_POINTER_BUTTON_STATE_RELEASED);
    } else {
        zwlr_virtual_pointer_v1_motion_absolute(pointer, ms, coordinates[0],
            coordinates[1], coordinates[2], coordinates[3]);
    }
    zwlr_virtual_pointer_v1_frame(pointer);
    int result = wl_display_roundtrip(display);
    zwlr_virtual_pointer_v1_destroy(pointer);
    wl_display_roundtrip(display);
    wl_display_disconnect(display);
    return result < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
}
