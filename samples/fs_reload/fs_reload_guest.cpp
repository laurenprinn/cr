// Guest plugin built against std::experimental::filesystem.
//
// Besides cr_main, it exports cr_should_reload, which the host looks up by
// name with GetProcAddress and calls with the plugin path and its new
// last_write_time whenever the plugin binary changes on disk.
#define _SILENCE_EXPERIMENTAL_FILESYSTEM_DEPRECATION_WARNING
#include <experimental/filesystem>

#include <chrono>
#include <cstdio>
#include <ctime>

#include "../../cr.h"

namespace fs = std::experimental::filesystem;

CR_EXPORT int cr_main(cr_plugin &ctx, cr_op operation) {
    if (operation == CR_LOAD) {
        std::printf("guest: loaded version %u\n", ctx.version);
    }
    return 0;
}

// Only accept a new build once it has been on disk for a little while, so the
// host doesn't try to load a DLL the linker is still writing.
CR_EXPORT bool cr_should_reload(const fs::path &file,
                                fs::file_time_type last_write) {
    using namespace std::chrono;

    const auto age = fs::file_time_type::clock::now() - last_write;

    const std::time_t t = fs::file_time_type::clock::to_time_t(last_write);
    std::tm utc = {};
    char when[64] = "?";
    if (gmtime_s(&utc, &t) == 0) {
        std::strftime(when, sizeof(when), "%Y-%m-%d %H:%M:%S UTC", &utc);
    }

    const bool ready = age >= milliseconds(500);
    std::printf("guest: %s last written %s (%lld ms ago) -> %s\n",
                file.filename().string().c_str(), when,
                (long long)duration_cast<milliseconds>(age).count(),
                ready ? "reload" : "wait");
    return ready;
}
