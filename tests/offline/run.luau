local FakeServer = require("./FakeServer")

FakeServer.run({
	["standard server"] = function(server)
		server.start()
		assert(server.invoke("GetServerType", server.join("Ash")) == "StandardServer")
	end,

	["private server with an owner"] = function(server)
		server.start("private", 123)
		assert(server.invoke("GetServerType", server.join("Ash")) == "VIPServer")
	end,

	["look up another player's wins and losses"] = function(server)
		server.start()
		local caller = server.join("Ash")
		server.join("Sam", { wins = 7, losses = 3 })
		local stats = server.invoke("GetPlayerWinLoss", caller, "Sam")
		assert(stats[1] == 7 and stats[2] == 3)
	end,

	["unknown and departed players default to zero"] = function(server)
		server.start()
		local caller = server.join("Ash")
		local stats = server.invoke("GetPlayerWinLoss", caller, "Sam")
		assert(stats[1] == 0 and stats[2] == 0)
		local other = server.join("Sam", { wins = 7, losses = 3 })
		server.leave(other)
		stats = server.invoke("GetPlayerWinLoss", caller, "Sam")
		assert(stats[1] == 0 and stats[2] == 0)
	end,
})
