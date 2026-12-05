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

-- NVIDIA module: hardware/driver detection and conditional execution.

local M = {}

--- Detects if an NVIDIA GPU or driver is present.
local function detect_nvidia()
    local f = io.open("/proc/driver/nvidia/version", "r")
    if f then
        f:close()
        hl.notification.create({ text="Nvidia Found via /proc", timeout=5000 })
        return true
    end
    local dev = io.open("/dev/nvidia0", "r")
    if dev then
        dev:close()
        hl.notification.create({ text="Nvidia Found va /dev", timeout=5000 })
        return true
    end
hl.notification.create({ text="Nvidia card not found", timeout=5000 })
    return false
end

-- Cache whether NVIDIA is available on first load
M.has_nvidia = detect_nvidia()

--- Detects a hybrid (Optimus) system: an Intel GPU alongside the NVIDIA one.
-- Checks the PCI vendor ID of each DRM card (0x8086 = Intel).
local function detect_intel()
    for i = 0, 15 do
        local f = io.open("/sys/class/drm/card" .. i .. "/device/vendor", "r")
        if f then
            local vendor = f:read("*l")
            f:close()
            if vendor == "0x8086" then
                return true
            end
        end
    end
    return false
end

M.is_hybrid = M.has_nvidia and detect_intel()
if M.is_hybrid then
    hl.notification.create({ text="Hybrid Intel + Nvidia graphics detected", timeout=5000 })
end

--- Executes fn() only when an NVIDIA GPU / driver is present.
-- @param fn   function  The function to call if on an NVIDIA machine.
function M.on_nvidia(fn)
    if M.has_nvidia then
        fn()
    end
end

--- Executes fn() only on a hybrid Intel + NVIDIA system.
-- @param fn   function  The function to call if on a hybrid machine.
function M.on_hybrid(fn)
    if M.is_hybrid then
        fn()
    end
end

--- Executes fn() only when NVIDIA is the sole GPU.
-- @param fn   function  The function to call if on an NVIDIA-only machine.
function M.on_nvidia_only(fn)
    if M.has_nvidia and not M.is_hybrid then
        fn()
    end
end

return M
