#include "../../apps/.host/shared/app-action.h"
#include <unistd.h>

/* A headless native host fixture; argv[1] is the launch binding, not bridge data. */
int main(int argc, char **argv) {
    if (argc < 2) return 64;
    char handler[PATH_MAX];
    const char *error = NULL;
    int status = wizardry_app_action_handler(argv[1], handler, &error);
    if (status) { fprintf(stderr, "%s\n", error); return status; }
    char **command = calloc((size_t)argc + 1, sizeof *command);
    if (!command) return 70;
    command[0] = "/bin/sh";
    command[1] = handler;
    for (int i = 2; i < argc; i++) command[i] = argv[i];
    execv(command[0], command);
    perror("app action fixture");
    free(command);
    return 71;
}
