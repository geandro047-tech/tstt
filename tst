-- ДАМПЕР СТЕНДОВ И ТРЕЙДОВ ДЛЯ PS99 (ОТДЕЛЬНЫЙ СКРИПТ)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Network = ReplicatedStorage:WaitForChild("Network")

local env = (type(getgenv) == "function" and getgenv()) or (type(shared) == "table" and shared) or _G
if type(env.PS99_DUMPER_STOP) == "function" then
	pcall(env.PS99_DUMPER_STOP)
end

local active = true
local logs = {}
local lastClipAt = 0

local function flushClipboard()
	if not active then return end
	if type(setclipboard) == "function" and (os.clock() - lastClipAt) >= 0.25 then
		lastClipAt = os.clock()
		pcall(setclipboard, table.concat(logs, "\n"))
	end
end

local function add(s)
	if not active then return end
	logs[#logs + 1] = tostring(s)
	print("[DUMP] " .. tostring(s))
	flushClipboard()
end

local oldNamecall = nil
if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
	local okHook, prev = pcall(function()
		return hookmetamethod(game, "__namecall", function(self, ...)
			if active and not checkcaller() then
				local method = getnamecallmethod()
				if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
					local low = self.Name:lower()
					if low:find("booth") or low:find("trad") then
						local args = { ... }
						local parts = {}
						for _, a in ipairs(args) do
							parts[#parts + 1] = typeof(a) .. "(" .. tostring(a) .. ")"
						end
						add("CALL -> " .. self.Name .. " (" .. method .. ") args: " .. table.concat(parts, ", "))
					end
				end
			end
			return oldNamecall(self, ...)
		end)
	end)
	if okHook and type(prev) == "function" then
		oldNamecall = prev
	end
end

env.PS99_DUMPER_STOP = function()
	active = false
	if type(oldNamecall) == "function" and type(hookmetamethod) == "function" then
		pcall(hookmetamethod, game, "__namecall", oldNamecall)
	end
	flushClipboard()
end

-- 1. Структура папок и объектов стендов в workspace
local things = workspace:FindFirstChild("__THINGS")
add("=== WORKSPACE.__THINGS ===")
if things then
	for _, ch in ipairs(things:GetChildren()) do
		if ch.Name:lower():find("booth") then
			add("Folder: " .. ch:GetFullName() .. " | children=" .. #ch:GetChildren())
			local first = ch:GetChildren()[1]
			if first then
				add("  Sample booth: " .. first.Name .. " (" .. first.ClassName .. ")")
				for k, v in pairs(first:GetAttributes()) do
					add("    Attr: " .. tostring(k) .. " = " .. tostring(v))
				end
				for _, d in ipairs(first:GetDescendants()) do
					if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("ValueBase") then
						add("    Desc: " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
					end
				end
			end
		end
	end
end

-- 2. Ремоуты в ReplicatedStorage.Network со словами Booth или Trad
add("=== NETWORK REMOTES (BOOTH / TRADE) ===")
for _, inst in ipairs(Network:GetDescendants()) do
	if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") then
		local low = inst.Name:lower()
		if low:find("booth") or low:find("trad") then
			add(inst.ClassName .. ": " .. inst.Name)
		end
	end
end

if oldNamecall then
	add("=== HOOK ACTIVE: ОТКРОЙ СТЕНД И ПРИМИ ТРЕЙД РУКАМИ ===")
else
	add("=== NO HOOKMETAMETHOD: СПИСОК РЕМОУТОВ УЖЕ В БУФЕРЕ ===")
end
