# Linux file dialogs

The 16 native Rust/egui applications share `packages/craft.nix` and use `rfd` with its XDG desktop portal backend. Because `rfd` dynamically loads `libdbus-1.so` at runtime and falls back to `zenity` if the portal is unavailable, missing either dependency can make Open and Save dialogs fail silently.

The Linux wrappers in `packages/craft.nix` add `libdbus-1.so` to `LD_LIBRARY_PATH` and `zenity` to `PATH` alongside the existing graphics and multimedia dependencies. Host GPU drivers, display servers, and desktop portals still come from the host system. Darwin wrappers and Tauri-based `artcraft` use separate recipes and are unaffected.

## Verification

Each Linux package runs `tests/dialog-runtime.py` during its install check on both the GUI and CLI wrapper. The test intercepts the wrapper's final `exec`, confirms `libdbus-1.so` loads cleanly, and verifies `zenity` resolves in the wrapped environment without launching the GUI or touching a live desktop session.

To test actual Open and Save windows in isolation, run the built binary inside a private namespace with Xvfb, software Mesa, a private D-Bus session, and synthetic files, exercising both a private GTK portal and the Zenity fallback.

## PhotoCraft drag-and-drop on Wayland

PhotoCraft's winit Wayland backend does not support native file drag-and-drop. Use File > Open or copy/paste, or switch PhotoCraft to XWayland in Preferences > Performance > Linux display server > X11 and restart the app.
