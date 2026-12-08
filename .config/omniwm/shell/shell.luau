-- The default style's full-width top bar ships with a 0% background, so the
-- native menu bar shows through it; an opaque fill covers it. Notifications
-- are dropped from the style's trailing widgets.
return {
    profiles = {
        default = {
            trailing = {
                "media",
                "volume",
                "wifi",
                "battery-details",
                "control-center",
                "system-stats",
                "clock",
            },
            workspaceBar = {
                solidBlackBackground = true,
                hideInNativeFullscreen = true,
            },
        },
    },
}
