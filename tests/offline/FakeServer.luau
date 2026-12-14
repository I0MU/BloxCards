-- Only the services used by Datahandlers. Each test gets a fresh server.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Instance = require("@lune/roblox").Instance

local path = "ServerScriptService/Handlers/Datahandlers.lua"
local source = fs.readFile(path)
local FakeServer = {}

local function signal()
	local listeners = {}
	return {
		Connect = function(_, callback)
			table.insert(listeners, callback)
		end,
		Fire = function(_, ...)
			for _, callback in ipairs(listeners) do
				callback(...)
			end
		end,
	}
end

local function container(name, child)
	return {
		WaitForChild = function(_, requested)
			assert(requested == name, "Unexpected child: " .. requested)
			return child
		end,
	}
end

local function newServer()
	local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
	local online, records = {}, {}
	local server = { players = players }

	function players:GetPlayers()
		return table.clone(online)
	end

	local function findByName(name)
		for _, player in ipairs(online) do
			if player.Name == name then
				return player
			end
		end
	end

	function server.join(name, stats)
		assert(not findByName(name), "Duplicate player: " .. name)
		local player = Instance.new("Player")
		player.Name = name
		table.insert(online, player)
		records[player] = stats or { wins = 0, losses = 0 }
		players.PlayerAdded:Fire(player)
		return player
	end

	function server.leave(player)
		local index = assert(table.find(online, player), "Player is offline")
		players.PlayerRemoving:Fire(player)
		table.remove(online, index)
		records[player] = nil
		player:Destroy()
	end

	local fires, invokes = {}, {}
	local network = {}
	function network.OnFire(name, callback)
		fires[name] = callback
	end
	function network.OnInvoke(name, callback)
		invokes[name] = callback
	end
	function server.fire(name, player, ...)
		assert(fires[name], "Missing OnFire: " .. name)
		fires[name](player, ...)
	end
	function server.invoke(name, player, ...)
		assert(invokes[name], "Missing OnInvoke: " .. name)
		return invokes[name](player, ...)
	end

	function server.start(privateId, ownerId)
		local config = {}
		local services = {
			Players = players,
			ServerScriptService = container("Modules", container("Config", config)),
		}
		local env = {
			Instance = Instance,
			game = {
				PrivateServerId = privateId or "",
				PrivateServerOwnerId = ownerId or 0,
				GetService = function(_, name)
					return services[name] or error("Unsupported service: " .. name)
				end,
			},
			require = function(module)
				assert(module == config, "Only Config is available")
				return config
			end,
		}
		local handler = luau.load(source, { debugName = path, environment = env, injectGlobals = true })()
		handler.Init(network, {
			FindByName = findByName,
			Get = function(player)
				return records[player]
			end,
		})
	end

	return server
end

function FakeServer.run(tests)
	local passed, total = 0, 0
	for name, test in pairs(tests) do
		total += 1
		local ok, err = pcall(test, newServer())
		if ok then
			passed += 1
			print("PASS", name)
		else
			warn("FAIL", name, err)
		end
	end
	print(string.format("%d/%d passed", passed, total))
	assert(total > 0 and passed == total, "Suite failed")
end

return FakeServer
