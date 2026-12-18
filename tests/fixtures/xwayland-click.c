#define _DEFAULT_SOURCE
#include <X11/Xlib.h>
#include <X11/extensions/XTest.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

int main(int argc, char **argv)
{
    const char *display_name = getenv("DISPLAY");
    if (argc != 3 || display_name == NULL || display_name[0] != ':')
        return EXIT_FAILURE;
    char *end_x = NULL, *end_y = NULL;
    const long x = strtol(argv[1], &end_x, 10);
    const long y = strtol(argv[2], &end_y, 10);
    if (end_x == argv[1] || *end_x != '\0' || end_y == argv[2] || *end_y != '\0' || x < 0 || y < 0)
        return EXIT_FAILURE;

    Display *display = XOpenDisplay(NULL);
    if (display == NULL || !XTestQueryExtension(display, &(int){0}, &(int){0}, &(int){0}, &(int){0}))
        return EXIT_FAILURE;
    const int screen = DefaultScreen(display);
    if (x >= DisplayWidth(display, screen) || y >= DisplayHeight(display, screen)) {
        XCloseDisplay(display);
        return EXIT_FAILURE;
    }
    XTestFakeMotionEvent(display, screen, (int)x, (int)y, CurrentTime);
    XSync(display, False);
    usleep(120000);
    XTestFakeButtonEvent(display, 1, True, CurrentTime);
    XSync(display, False);
    usleep(50000);
    XTestFakeButtonEvent(display, 1, False, CurrentTime);
    XSync(display, False);
    XCloseDisplay(display);
    return EXIT_SUCCESS;
}
