-- Requires the Deck Builder status feature. Run separately from the baseline.
local FakeServer = require("./FakeServer")
local Instance = require("@lune/roblox").Instance

local function expectStatus(player, expected)
	local status = player:FindFirstChild(player.Name)
	assert(status and status:IsA("StringValue"), "Missing status for " .. player.Name)
	assert(status.Value == expected, string.format("%s: expected %s, got %s", player.Name, expected, status.Value))
	return status
end

FakeServer.run({
	["new players have the player list fields"] = function(server)
		server.start()
		local status = expectStatus(server.join("Ash"), "Roaming")
		for _, name in ipairs({ "SubPlayer", "OtherPlayer" }) do
			local child = status:FindFirstChild(name)
			assert(child and child:IsA("StringValue") and child.Value == "", "Invalid " .. name)
		end
	end,

	["players online before startup are initialized"] = function(server)
		local player = server.join("Ash")
		server.start()
		expectStatus(player, "Roaming")
	end,

	["an existing status gains missing fields without losing its value"] = function(server)
		local player = server.join("Ash")
		local status = Instance.new("StringValue")
		status.Name, status.Value, status.Parent = player.Name, "Waiting", player
		server.start()
		assert(expectStatus(player, "Waiting") == status)
		assert(status.SubPlayer.Value == "" and status.OtherPlayer.Value == "")
	end,

	["open and close update the same status object"] = function(server)
		server.start()
		local player = server.join("Ash")
		local status = expectStatus(player, "Roaming")
		server.fire("EnterInventory", player)
		assert(expectStatus(player, "Inventory") == status)
		server.fire("LeaveInventory", player)
		assert(expectStatus(player, "Roaming") == status)
	end,

	["empty status can enter, repeated events are harmless"] = function(server)
		server.start()
		local player = server.join("Ash")
		expectStatus(player, "Roaming").Value = ""
		server.fire("LeaveInventory", player)
		expectStatus(player, "")
		for _ = 1, 2 do
			server.fire("EnterInventory", player)
			expectStatus(player, "Inventory")
		end
		for _ = 1, 2 do
			server.fire("LeaveInventory", player)
			expectStatus(player, "Roaming")
		end
	end,

	["only the sender changes, even with an extra player argument"] = function(server)
		server.start()
		local a, b = server.join("Ash"), server.join("Sam")
		server.fire("EnterInventory", a, b)
		expectStatus(a, "Inventory")
		expectStatus(b, "Roaming")
		server.fire("EnterInventory", b)
		server.fire("LeaveInventory", a, b)
		expectStatus(a, "Roaming")
		expectStatus(b, "Inventory")
	end,

	["inventory events preserve other activities"] = function(server)
		server.start()
		local player = server.join("Ash")
		local status = expectStatus(player, "Roaming")
		status.Value = "Battling"
		server.fire("EnterInventory", player)
		expectStatus(player, "Battling")
		status.Value = "Trading"
		server.fire("LeaveInventory", player)
		expectStatus(player, "Trading")
	end,

	["repeat initialization preserves status and children"] = function(server)
		server.start()
		local player = server.join("Ash")
		local status = expectStatus(player, "Roaming")
		status.Value = "Battling"
		status.OtherPlayer.Value = "Sam"
		server.players.PlayerAdded:Fire(player)
		assert(expectStatus(player, "Battling") == status)
		assert(status.OtherPlayer.Value == "Sam")
		assert(#player:GetChildren() == 1 and #status:GetChildren() == 2)
	end,
})
