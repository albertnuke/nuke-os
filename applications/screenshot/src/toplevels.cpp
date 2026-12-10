// Nuke Screenshot: the windows a Wayland compositor lets us capture. MIT.
#include "toplevels.h"
#include "ext-foreign-toplevel-list-v1-client.h"
#include <cstring>
#include <memory>
#include <vector>
#include <wayland-client.h>

namespace {
struct Window : Toplevel {
    ext_foreign_toplevel_handle_v1 *handle = nullptr;
    bool closed = false;
};
struct State {
    ext_foreign_toplevel_list_v1 *list = nullptr;
    bool source = false, copy = false;
    std::vector<std::unique_ptr<Window>> windows;
};

const ext_foreign_toplevel_handle_v1_listener handleListener = {
    [](void *d, ext_foreign_toplevel_handle_v1 *) { static_cast<Window *>(d)->closed = true; },
    [](void *, ext_foreign_toplevel_handle_v1 *) {},
    [](void *d, ext_foreign_toplevel_handle_v1 *, const char *s) { static_cast<Window *>(d)->title = QString::fromUtf8(s); },
    [](void *d, ext_foreign_toplevel_handle_v1 *, const char *s) { static_cast<Window *>(d)->appId = QString::fromUtf8(s); },
    [](void *d, ext_foreign_toplevel_handle_v1 *, const char *s) { static_cast<Window *>(d)->id = QString::fromUtf8(s); },
};

const ext_foreign_toplevel_list_v1_listener listListener = {
    [](void *d, ext_foreign_toplevel_list_v1 *, ext_foreign_toplevel_handle_v1 *handle) {
        auto window = std::make_unique<Window>();
        window->handle = handle;
        ext_foreign_toplevel_handle_v1_add_listener(handle, &handleListener, window.get());
        static_cast<State *>(d)->windows.push_back(std::move(window));
    },
    [](void *, ext_foreign_toplevel_list_v1 *) {},
};

const wl_registry_listener registryListener = {
    [](void *d, wl_registry *registry, uint32_t name, const char *interface, uint32_t) {
        auto *s = static_cast<State *>(d);
        if (!std::strcmp(interface, ext_foreign_toplevel_list_v1_interface.name)) {
            s->list = static_cast<ext_foreign_toplevel_list_v1 *>(
                wl_registry_bind(registry, name, &ext_foreign_toplevel_list_v1_interface, 1));
            ext_foreign_toplevel_list_v1_add_listener(s->list, &listListener, s);
        } else if (!std::strcmp(interface, "ext_foreign_toplevel_image_capture_source_manager_v1")) {
            s->source = true;
        } else if (!std::strcmp(interface, "ext_image_copy_capture_manager_v1")) {
            s->copy = true;
        }
    },
    [](void *, wl_registry *, uint32_t) {},
};
}

QList<Toplevel> listToplevels(bool *capturable)
{
    *capturable = false;
    wl_display *display = wl_display_connect(nullptr);
    if (!display)
        return {};
    State state;
    wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registryListener, &state);
    // Globals, then the list, then each window's details.
    for (int i = 0; i < 3 && wl_display_roundtrip(display) >= 0; ++i) { }
    *capturable = state.list && state.source && state.copy;

    QList<Toplevel> windows;
    for (const auto &w : state.windows) {
        if (!w->closed && !w->id.isEmpty())
            windows.append(*w);
        ext_foreign_toplevel_handle_v1_destroy(w->handle);
    }
    if (state.list)
        ext_foreign_toplevel_list_v1_destroy(state.list);
    wl_registry_destroy(registry);
    wl_display_disconnect(display);
    return windows;
}
