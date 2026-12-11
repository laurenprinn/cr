// Host (caller). cr.h looks up the guest's cr_copy_assets export by name and
// calls it with fs::path arguments, using whichever fs namespace cr.h was
// compiled with.
#include <chrono>
#include <cstdio>
#include <thread>

#define CR_HOST CR_UNSAFE
#include "../../cr.h"

int main(int argc, char *argv[]) {
    if (argc < 2) {
        std::fprintf(stderr, "usage: %s <path to fs_assets_guest.dll>\n",
                     argv[0]);
        return 1;
    }

    std::printf("host: cr.h is using %s\n",
                CR_USE_STD_FILESYSTEM ? "std::filesystem"
                                      : "std::experimental::filesystem");

    cr_plugin ctx;
    cr_plugin_load(ctx, argv[1]);
    for (int i = 0; i < 3; i++) {
        cr_plugin_update(ctx);
        std::fflush(stdout);
        std::fflush(stderr);
        std::this_thread::sleep_for(std::chrono::milliseconds(50));
    }

    std::printf("host: plugin version %u\n", ctx.version);
    cr_plugin_close(ctx);
    return 0;
}
