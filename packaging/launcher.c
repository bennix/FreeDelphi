#include <mach-o/dyld.h>
#include <libgen.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv) {
    char exe[PATH_MAX], script[PATH_MAX];
    uint32_t length = sizeof(exe);
    if (_NSGetExecutablePath(exe, &length)) return 1;
    snprintf(script, sizeof(script), "%s/../Resources/start", dirname(exe));
    char **args = calloc(argc + 2, sizeof(char *));
    if (!args) return 1;
    args[0] = "/bin/bash"; args[1] = script;
    for (int i = 1; i < argc; i++) args[i+1] = argv[i];
    execv(args[0], args);
    perror("FreeDelphi launcher");
    return 1;
}
