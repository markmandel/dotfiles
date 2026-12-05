--[[
Copyright 2026 Mark Mandel All Rights Reserved.

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
]]

---------------------------------
--- ENVIRONMENT VARIABLES ---
---------------------------------

local nvidia = require("includes.nvidia")

-- See https://wiki.hyprland.org/Configuring/Environment-variables/

hl.env("XCURSOR_SIZE",  "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Nvidia-only: render and decode on the NVIDIA GPU.
-- nvidia-vaapi-driver defaults to NVD_BACKEND=direct, so it isn't set here.
nvidia.on_nvidia_only(function ()
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
end)

-- Hybrid (Intel + Nvidia): Hyprland composites on the Intel iGPU, so decode
-- video there too, avoiding cross-GPU copies and keeping the dGPU asleep.
-- No global __GLX_VENDOR_LIBRARY_NAME; use prime-run to offload apps to Nvidia.
nvidia.on_hybrid(function ()
    hl.env("LIBVA_DRIVER_NAME", "iHD")
end)

-- Themeing
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- Wayland

-- Push Electron apps (like Discord) to use wayland.
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Claude Desktop Wayland
hl.env("CLAUDE_USE_WAYLAND", "1")
