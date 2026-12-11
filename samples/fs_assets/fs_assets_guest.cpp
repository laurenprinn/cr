// Guest (callee). Built once, before the toolset upgrade, against
// std::experimental::filesystem, and never rebuilt.
#define _SILENCE_EXPERIMENTAL_FILESYSTEM_DEPRECATION_WARNING
#include <experimental/filesystem>
#include <cstdio>
#include "../../cr.h"

namespace fs = std::experimental::filesystem;

// cr loads a versioned copy of this DLL (fs_assets_guest0.dll, ...). Put the
// data file the guest needs next to that copy. Failures are reported the way
// the filesystem library reports them: by throwing fs::filesystem_error.
CR_EXPORT void cr_copy_assets(const fs::path &plugin_file,
                              const fs::path &loaded_file) {
    auto from = plugin_file;
    from.replace_extension(".dat");
    auto to = loaded_file;
    to.replace_extension(".dat");

    fs::copy_file(from, to, fs::copy_options::overwrite_existing);

    std::printf("guest: copied %s -> %s\n", from.filename().string().c_str(),
                to.filename().string().c_str());
}

CR_EXPORT int cr_main(cr_plugin &ctx, cr_op operation) {
    if (operation == CR_LOAD) {
        std::printf("guest: loaded version %u\n", ctx.version);
    }
    return 0;
}
