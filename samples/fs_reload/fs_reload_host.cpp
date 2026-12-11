// Host that hot-reloads fs_reload_guest.dll through cr.h.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <thread>

#define CR_HOST CR_UNSAFE
#include "../../cr.h"

int main(int argc, char *argv[]) {
    if (argc < 2) {
        std::fprintf(stderr, "usage: %s <path to fs_reload_guest.dll> [seconds]\n", argv[0]);
        return 1;
    }
    const int seconds = argc > 2 ? std::atoi(argv[2]) : 5;

    cr_plugin ctx;
    cr_plugin_load(ctx, argv[1]);

    const auto end = std::chrono::steady_clock::now() + std::chrono::seconds(seconds);
    while (std::chrono::steady_clock::now() < end) {
        if (cr_plugin_update(ctx) < 0) {
            std::printf("host: plugin update failed (%d)\n", ctx.failure);
            break;
        }
        std::fflush(stdout);
        std::this_thread::sleep_for(std::chrono::milliseconds(250));
    }

    std::printf("host: final plugin version %u\n", ctx.version);
    cr_plugin_close(ctx);
    return 0;
}
