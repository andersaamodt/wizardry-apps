#ifndef WIZARDRY_APP_ACTION_H
#define WIZARDRY_APP_ACTION_H

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

/* app_root comes only from the host's launch binding, never bridge argv.
 * Apps opt in by shipping scripts/app-actions.sh. The handler owns its closed
 * action set. No frontend-provided executable or relative path is resolved. */
static int wizardry_app_action_handler(const char *app_root,
                                       char handler[PATH_MAX],
                                       const char **error) {
    char root[PATH_MAX];
    char candidate[PATH_MAX];
    struct stat info;
    *error = "app action handler unavailable";
    if (!app_root || !realpath(app_root, root) ||
        stat(root, &info) != 0 || !S_ISDIR(info.st_mode)) return 69;
    int length = snprintf(candidate, sizeof candidate, "%s/scripts/app-actions.sh", root);
    if (length < 0 || (size_t)length >= sizeof candidate ||
        !realpath(candidate, handler)) return 69;
    size_t root_length = strlen(root);
    if (strncmp(handler, root, root_length) != 0 ||
        handler[root_length] != '/' ||
        stat(handler, &info) != 0 || !S_ISREG(info.st_mode)) {
        *error = "app action handler must be a regular file within the current app";
        return 65;
    }
    *error = "";
    return 0;
}
#endif
