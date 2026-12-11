# fs_assets: a std::experimental::filesystem guest called by a std::filesystem host

This sample uses cr.h, a real hot-reload library, as the caller. The guest DLL is the callee. Both sides start out on
`std::experimental::filesystem`, which is what cr.h was written against.

- The guest (`fs_assets_guest.cpp`) exports a fixed name next to `cr_main`:

  ```cpp
  CR_EXPORT void cr_copy_assets(const fs::path &plugin_file, const fs::path &loaded_file); // fs = std::experimental::filesystem
  ```

  cr.h loads a versioned copy of the plugin (`fs_assets_guest0.dll`, ...). The guest copies its data file next to that
  copy with `fs::copy_file`, which throws `fs::filesystem_error` if the file can't be copied.

- The host (cr.h, `cr_plugin_load_internal`) finds the export with `GetProcAddress(handle, "cr_copy_assets")`, casts
  it to `void (*)(const fs::path &, const fs::path &)` using its own `fs`, calls it, and handles failure with
  `catch (const fs::filesystem_error &)`: it reports the error, unloads that copy, and tries again later.

cr.h uses `std::experimental::filesystem` whenever `<experimental/filesystem>` exists. MSVC 14.52 removed that header,
so a host rebuilt with 14.52 has no choice and gets `std::filesystem`. The guest, built earlier with 14.44, is not
rebuilt.

## What breaks

Nothing at build or link time. `cr_copy_assets` is an `extern "C"` name, so it carries no parameter types, and
`GetProcAddress` returns an untyped pointer.

Passing the paths still works after the upgrade. `std::experimental::filesystem::path` and `std::filesystem::path` are
both a single `std::wstring` on MSVC, so the guest reads the host's paths correctly and copies the file.

Reporting an error does not. The two libraries have different `filesystem_error` classes:

| | Exception type the guest throws | Exception type the host catches |
|---|---|---|
| Before the upgrade (14.44 host) | `std::experimental::filesystem::v1::filesystem_error` | `std::experimental::filesystem::v1::filesystem_error` |
| After the upgrade (14.52 host) | `std::experimental::filesystem::v1::filesystem_error` | `std::filesystem::filesystem_error` |

After the upgrade the host's handler no longer matches, the exception leaves `cr_plugin_update` uncaught, and the
process is terminated (`0xC0000409`) instead of reporting the problem and retrying. The only common base class is
`std::system_error`.

## Running it

From any command prompt, with VS 2026 and its "MSVC v14.44" side-by-side toolset installed:

```
build.cmd
powershell -File run_demo.ps1 -Build before -Assets present
powershell -File run_demo.ps1 -Build before -Assets missing
powershell -File run_demo.ps1 -Build after -Assets present
powershell -File run_demo.ps1 -Build after -Assets missing
```

`build.cmd` builds the guest and `host_before_upgrade.exe` with MSVC 14.44, and `host_after_upgrade.exe` with MSVC
14.52. `-Assets missing` deletes the guest's data file so `cr_copy_assets` fails.

Output:

```
===== host before upgrade, assets present
host: cr.h is using std::experimental::filesystem
guest: copied fs_assets_guest.dat -> fs_assets_guest0.dat
guest: loaded version 1
host: plugin version 1
host exit code: 0x00000000

===== host before upgrade, assets missing
host: cr.h is using std::experimental::filesystem
Couldn't copy plugin assets: copy_file(p1, p2, options): invalid arguments: operation not permitted
Couldn't copy plugin assets: copy_file(p1, p2, options): invalid arguments: operation not permitted
Couldn't copy plugin assets: copy_file(p1, p2, options): invalid arguments: operation not permitted
host: plugin version 0
host exit code: 0x00000000

===== host after upgrade, assets present
host: cr.h is using std::filesystem
guest: copied fs_assets_guest.dat -> fs_assets_guest0.dat
guest: loaded version 1
host: plugin version 1
host exit code: 0x00000000

===== host after upgrade, assets missing
host exit code: 0xC0000409
```

Changing the host's handler to `catch (const std::system_error &)` makes the 14.52 host report the error and exit
normally, which shows the crash comes from the handler not matching.

## Notes

- The guest still runs in the 14.52 host's process because `msvcp140.dll` keeps the experimental filesystem exports
  even though the 14.52 headers no longer declare them.
- `cr_copy_assets` is not part of upstream cr. It is added here, along with the `CR_USE_STD_FILESYSTEM` switch, to give
  the host a fixed-name export that takes `fs::path`.
