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

static int send_keys(struct wl_display *display, uint32_t ms, unsigned long key)
{
    if (!seat || !keyboard_manager || key > KEY_MAX)
        return EXIT_FAILURE;
    struct xkb_context *context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (!context)
        return EXIT_FAILURE;
    struct xkb_keymap *keymap = xkb_keymap_new_from_names(context, NULL, XKB_KEYMAP_COMPILE_NO_FLAGS);
    char *text = keymap ? xkb_keymap_get_as_string(keymap, XKB_KEYMAP_FORMAT_TEXT_V1) : NULL;
    int fd = memfd_create("review-keymap", MFD_CLOEXEC);
    int result = EXIT_FAILURE;
    if (text && fd >= 0) {
        size_t size = strlen(text) + 1;
        if (write(fd, text, size) == (ssize_t)size) {
            struct zwp_virtual_keyboard_v1 *keyboard =
                zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboard_manager, seat);
            zwp_virtual_keyboard_v1_keymap(keyboard, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, size);
            zwp_virtual_keyboard_v1_key(keyboard, ms, key, WL_KEYBOARD_KEY_STATE_PRESSED);
            zwp_virtual_keyboard_v1_key(keyboard, ms + 1, key, WL_KEYBOARD_KEY_STATE_RELEASED);
            result = wl_display_roundtrip(display) < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
            zwp_virtual_keyboard_v1_destroy(keyboard);
            wl_display_roundtrip(display);
        }
    }
    if (fd >= 0)
        close(fd);
    free(text);
    if (keymap)
        xkb_keymap_unref(keymap);
    xkb_context_unref(context);
    return result;
}

int main(int argc, char **argv)
{
    const char *runtime = getenv("XDG_RUNTIME_DIR");
    const char *display_name = getenv("WAYLAND_DISPLAY");
    char socket[PATH_MAX];
    struct stat info;

    /* Accept only the disposable compositor's local socket. */
    if ((argc != 5 && argc != 2) || !runtime || strncmp(runtime, "/tmp/ah-review.", 15) != 0 ||
        !display_name || strncmp(display_name, "wayland-", 8) != 0 ||
        strchr(display_name, '/') ||
        snprintf(socket, sizeof socket, "%s/%s", runtime, display_name) >= (int)sizeof socket ||
        lstat(socket, &info) != 0 || !S_ISSOCK(info.st_mode) || info.st_uid != getuid())
        return EXIT_FAILURE;

    unsigned long coordinates[4];
    for (int i = 0; i < argc - 1; ++i) {
        char *end;
        coordinates[i] = strtoul(argv[i + 1], &end, 10);
        if (end == argv[i + 1] || *end != '\0' || coordinates[i] > 32768)
            return EXIT_FAILURE;
    }
    if (argc == 5 && (coordinates[0] >= coordinates[2] || coordinates[1] >= coordinates[3]))
        return EXIT_FAILURE;

    struct wl_display *display = wl_display_connect(socket);
    if (!display)
        return EXIT_FAILURE;
    struct wl_registry *registry = wl_display_get_registry(display);
    const struct wl_registry_listener listener = { global, removed };
    wl_registry_add_listener(registry, &listener, NULL);
    if (wl_display_roundtrip(display) < 0)
        return EXIT_FAILURE;

    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    uint32_t ms = (uint32_t)(now.tv_sec * 1000UL + now.tv_nsec / 1000000);
    if (argc == 2) {
        int result = send_keys(display, ms, coordinates[0]);
        wl_display_disconnect(display);
        return result;
    }
    if (!manager)
        return EXIT_FAILURE;
    struct zwlr_virtual_pointer_v1 *pointer =
        zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, NULL);
    zwlr_virtual_pointer_v1_motion_absolute(pointer, ms, coordinates[0],
        coordinates[1], coordinates[2], coordinates[3]);
    zwlr_virtual_pointer_v1_frame(pointer);
    if (wl_display_roundtrip(display) < 0)
        return EXIT_FAILURE;
    zwlr_virtual_pointer_v1_button(pointer, ms, BTN_LEFT, WL_POINTER_BUTTON_STATE_PRESSED);
    zwlr_virtual_pointer_v1_frame(pointer);
    zwlr_virtual_pointer_v1_button(pointer, ms + 1, BTN_LEFT, WL_POINTER_BUTTON_STATE_RELEASED);
    zwlr_virtual_pointer_v1_frame(pointer);
    int result = wl_display_roundtrip(display);
    wl_display_disconnect(display);
    return result < 0 ? EXIT_FAILURE : EXIT_SUCCESS;
}
