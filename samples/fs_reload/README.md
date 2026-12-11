# fs_reload: std::experimental::filesystem vs std::filesystem across a GetProcAddress boundary

This sample uses cr.h, a real hot-reload library, as the caller. The guest DLL is the callee.

- The guest (`fs_reload_guest.cpp`) is built against `std::experimental::filesystem`. Besides `cr_main`, it
  exports a second fixed name:

  ```cpp
  CR_EXPORT bool cr_should_reload(const fs::path &file, fs::file_time_type last_write); // fs = std::experimental::filesystem
  ```

  It only accepts a new build once the file has been on disk for 500 ms, so the host never loads a DLL the linker
  is still writing.

- The host (cr.h, `cr_plugin_changed`) finds that export with `GetProcAddress(handle, "cr_should_reload")`. It
  casts the result to `bool (*)(const fs::path &, fs::file_time_type)` using whichever `fs` cr.h was compiled with,
  then calls it each time the plugin binary changes.

cr.h picks the namespace at compile time (`CR_USE_STD_FILESYSTEM`):

| Host build | `fs` in cr.h |
|---|---|
| MSVC before 14.14, or any MSVC in C++14 mode | `std::experimental::filesystem` |
| MSVC 14.14+ (VS 2017 15.7, v141) in C++17 mode | `std::filesystem` |

## What breaks

`GetProcAddress` returns an untyped pointer and `extern "C"` names carry no parameter types, so nothing checks that
the two sides agree. Both parameters have the same size and layout in the two namespaces, so the call goes through
and nothing crashes:

- `path` is a `std::wstring` in both.
- `file_time_type` is a 64-bit count of 100 ns ticks in both, but measured from a different epoch:

| Header | `file_time_type` | Epoch |
|---|---|---|
| `<experimental/filesystem>` (14.11, 14.13, ...) | `std::chrono::system_clock::time_point` | 1970-01-01 |
| `<filesystem>` (14.14 and later) | `std::chrono::time_point<std::filesystem::_File_time_clock>` | 1601-01-01 |

A host built with `std::filesystem` passes a 1601-based time. The experimental guest reads it as 1970-based, so the
plugin appears to have been written 369 years in the future. Its "has the file settled?" check never passes, and
hot reload silently stops working. There is no crash, error, or warning.

## Running it

From an "x64 Native Tools Command Prompt for VS":

```
build.cmd
powershell -File run_demo.ps1 -Build before
powershell -File run_demo.ps1 -Build after
```

`build.cmd` builds the guest once, plus two hosts:

- `host_before_upgrade.exe`, built as C++14, so cr.h uses `std::experimental::filesystem`.
- `host_after_upgrade.exe`, built as C++17, so cr.h uses `std::filesystem` on MSVC 14.14+.

`run_demo.ps1` starts a host and touches the guest DLL after 1.5 s, the way a rebuild would.

Output with MSVC 14.44:

```
===== host built before the upgrade
host: cr.h is using std::experimental::filesystem
guest: loaded version 1
guest: fs_reload_guest.dll last written 2026-12-11 00:54:57 UTC (197 ms ago) -> wait
guest: fs_reload_guest.dll last written 2026-12-11 00:54:57 UTC (460 ms ago) -> wait
guest: fs_reload_guest.dll last written 2026-12-11 00:54:57 UTC (725 ms ago) -> reload
guest: loaded version 2
host: final plugin version 2

===== host built after the upgrade
host: cr.h is using std::filesystem
guest: loaded version 1
guest: fs_reload_guest.dll last written 2395-12-11 00:55:03 UTC (-11644473599863 ms ago) -> wait
guest: fs_reload_guest.dll last written 2395-12-11 00:55:03 UTC (-11644473599600 ms ago) -> wait
...
guest: fs_reload_guest.dll last written 2395-12-11 00:55:03 UTC (-11644473596989 ms ago) -> wait
host: final plugin version 1
```

`-11644473600000` ms is the gap between 1601-01-01 and 1970-01-01.

## Toolset notes

- In a v141 setup, the guest stays on the toolset it was built with (for example 14.11) and only the host moves to
  14.14+ in C++17 mode. The `file_time_type` definitions in the table above are taken from the 14.11 and 14.14
  headers; 14.15 and 14.16 match 14.14.
- MSVC 14.44 still ships `<experimental/filesystem>` (deprecated, hence `_SILENCE_EXPERIMENTAL_FILESYSTEM_DEPRECATION_WARNING`),
  so `build.cmd` can produce both sides with one toolset. MSVC 14.52 removed the header, so the guest can no longer
  be rebuilt there. A guest DLL built earlier still loads, because `msvcp140.dll` keeps the experimental filesystem
  exports.
