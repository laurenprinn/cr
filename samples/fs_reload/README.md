# fs_reload: checking when to reload a plugin

This is a synthetic sample, not a production feature or incident. The caller is `fs_reload_host.exe`, which
includes `cr.h`. The callee is `fs_reload_guest.dll`. Both use `std::experimental::filesystem`.

- The guest (`fs_reload_guest.cpp`) defines a sample-only export next to `cr_main`:

  ```cpp
  CR_EXPORT bool cr_should_reload(const fs::path &file, fs::file_time_type last_write); // fs = std::experimental::filesystem
  ```

  It waits until the file's last-write time is at least 500 ms old before allowing a reload.

- The host (cr.h, `cr_plugin_changed`) finds that export with `GetProcAddress(handle, "cr_should_reload")`. It
  casts the result to `bool (*)(const fs::path &, fs::file_time_type)`, then calls it when the plugin binary changes.

## Running it

From an x64 MSVC developer command prompt configured for a toolset with `<experimental/filesystem>`, such as MSVC 14.44:

```
build.cmd
powershell -File run_demo.ps1
```

`build.cmd` builds both binaries in `out`. Use `build.cmd host` or `build.cmd guest` to build just one.
`run_demo.ps1` starts the host and touches the guest DLL to trigger a reload. The host should report
`host: final plugin version 2`.
