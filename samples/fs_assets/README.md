# fs_assets: copying plugin assets

This is a synthetic sample, not a production feature or incident. The caller is `fs_assets_host.exe`, which
includes `cr.h`. The callee is `fs_assets_guest.dll`. Both use `std::experimental::filesystem`.

- The guest (`fs_assets_guest.cpp`) defines a sample-only export next to `cr_main`:

  ```cpp
  CR_EXPORT void cr_copy_assets(const fs::path &plugin_file, const fs::path &loaded_file); // fs = std::experimental::filesystem
  ```

  cr.h loads a versioned copy of the plugin (`fs_assets_guest0.dll`, ...). The guest copies its data file next to that
  copy with `fs::copy_file`, which throws `fs::filesystem_error` if the file can't be copied.

- The host (cr.h, `cr_plugin_load_internal`) finds the export with `GetProcAddress(handle, "cr_copy_assets")`, casts
  it to `void (*)(const fs::path &, const fs::path &)`, calls it, and handles failure with
  `catch (const fs::filesystem_error &)`: it reports the error, unloads that copy, and tries again later.

## Running it

From an x64 MSVC developer command prompt configured for a toolset with `<experimental/filesystem>`, such as MSVC 14.44:

```
build.cmd
powershell -File run_demo.ps1 -Assets present
powershell -File run_demo.ps1 -Assets missing
```

`build.cmd` builds both binaries in `out`. Use `build.cmd host` or `build.cmd guest` to build just one.
With `-Assets present`, the guest copies the data file and loads as version 1. With `-Assets missing`,
the host reports the copy error, retries, and exits normally with the plugin still at version 0.
