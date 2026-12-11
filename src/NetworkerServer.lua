local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")

local Logger = require(script.Parent.Logger)
local Middleware = require(script.Parent.Middleware)

--Uniform instance type for all remotes

type RequestInstance = {
	Callback: Callback?,
	Error: string?,
}

type RemoteInstance = RemoteEvent | RemoteFunction | UnreliableRemoteEvent -- may be nil because Request does not have an Instance

--Uniform type for all remotes
export type RemoteBase = {
	Name: string,
	Instance: RemoteInstance?, -- may be nil because Request does not have an Instance
	--Middlewares: { [number]: (any) -> Callback },
	--GlobalMiddlewares: { [string | number]: GlobalMiddlewareDefinition },
	DisabledGlobalMiddlewares: { string | number },
	--States: {
	--	MiddlewaresSet: boolean,
	--},
	Settings: {
		UseGlobalMiddlewares: boolean,
	},
	SetMiddlewares: (self: RemoteBase, middlewares: { (any) -> Callback }) -> (),
	Destroy: (self: RemoteBase) -> (),
}

--RemoteEventDefinition
export type RemoteEventDef = {
	Name: string,
	Instance: RemoteEvent,
	--Middlewares: { [number]: (any) -> Callback },
	--GlobalMiddlewares: { [string | number]: GlobalMiddlewareDefinition },
	DisabledGlobalMiddlewares: { string | number },
	--States: {
	--	MiddlewaresSet: boolean,
	--},
	Settings: {
		UseGlobalMiddlewares: boolean,
	},
	Connect: (self: RemoteEventDef, callback: Callback) -> RBXScriptConnection,
	Once: (self: RemoteEventDef, callback: Callback) -> RBXScriptConnection?,
	OncePlayer: (self: RemoteEventDef, approvedPlayer: Player, callback: Callback) -> RBXScriptConnection?,
	FireClient: (self: RemoteEventDef, player: Player, ...any) -> (),
	FireAllClients: (self: RemoteEventDef, ...any) -> (),
	FireExcept: (self: RemoteEventDef, players: { Player }, ...any) -> (),
	SetMiddlewares: (self: RemoteBase, middlewares: { (any) -> Callback }) -> (),
	Destroy: (self: RemoteBase) -> (),
}

export type UnreliableDef = {
	Name: string,
	Instance: UnreliableRemoteEvent,
	--Middlewares: { [number]: (any) -> Callback },
	--GlobalMiddlewares: { [string | number]: GlobalMiddlewareDefinition },
	DisabledGlobalMiddlewares: { string | number },
	--States: {
	--	MiddlewaresSet: boolean,
	--},
	Settings: {
		UseGlobalMiddlewares: boolean,
	},
	Connect: (self: RemoteEventDef, callback: Callback) -> RBXScriptConnection,
	Once: (self: RemoteEventDef, callback: Callback) -> RBXScriptConnection?,
	OncePlayer: (self: RemoteEventDef, approvedPlayer: Player, callback: Callback) -> RBXScriptConnection?,
	FireClient: (self: RemoteEventDef, player: Player, ...any) -> (),
	FireAllClients: (self: RemoteEventDef, ...any) -> (),
	FireExcept: (self: RemoteEventDef, players: { Player }, ...any) -> (),
	SetMiddlewares: (self: RemoteBase, middlewares: { (any) -> Callback }) -> (),
	Destroy: (self: RemoteBase) -> (),
}

--RemoteFunctionDefinition
export type RemoteFunctionDef = {
	Name: string,
	Instance: RemoteFunction,
	--Middlewares: { [number]: (any) -> Callback },
	--GlobalMiddlewares: { [string | number]: GlobalMiddlewareDefinition },
	DisabledGlobalMiddlewares: { string | number },
	--States: {
	--	MiddlewaresSet: boolean,
	--},
	Settings: {
		UseGlobalMiddlewares: boolean,
	},
	InvokeClient: (self: RemoteFunctionDef, player: Player, ...any) -> (boolean?, any?),
	Bind: (self: RemoteBase, callback: Callback) -> BindingDef,
	SetMiddlewares: (self: RemoteBase, middlewares: { (any) -> Callback }) -> (),
	Destroy: (self: RemoteBase) -> (),
}

--RequestDefinition
export type RequestDef = {
	Name: string,
	--Instance: RequestInstance,
	--Middlewares: { [number]: (any) -> Callback },
	--GlobalMiddlewares: { [string | number]: GlobalMiddlewareDefinition },
	DisabledGlobalMiddlewares: { string | number },
	--States: {
	--	MiddlewaresSet: boolean,
	--},
	Settings: {
		UseGlobalMiddlewares: boolean,
	},
	Bind: (self: RemoteBase, callback: Callback) -> BindingDef,
	SetMiddlewares: (self: RemoteBase, middlewares: { (any) -> Callback }) -> (),
	Destroy: (self: RemoteBase) -> (),
}

--RemoteEvent registry type
type RemoteEventRegistry = {
	[string]: {
		Instance: RemoteEvent,
		Middlewares: { Callback },
		GlobalMiddlewares: GlobalMiddlewareCallbacks,
		States: {
			MiddlewaresSet: boolean,
		},
		Self: RemoteEventDef,
	},
}

type UnreliableRegistry = {
	[string]: {
		Instance: UnreliableRemoteEvent,
		Middlewares: { Callback },
		GlobalMiddlewares: GlobalMiddlewareCallbacks,
		States: {
			MiddlewaresSet: boolean,
		},
		Self: UnreliableDef,
	},
}

--RemoteFunction registry type
type RemoteFunctionRegistry = {
	[string]: {
		Instance: RemoteFunction,
		Middlewares: { Callback },
		GlobalMiddlewares: GlobalMiddlewareCallbacks,
		States: {
			MiddlewaresSet: boolean,
		},
		Self: RemoteFunctionDef,
	},
}

--Request registry type
type RequestRegistry = {
	[string]: {
		Instance: {
			Callback: Callback?,
			Error: string?,
		},
		Middlewares: { Callback },
		GlobalMiddlewares: GlobalMiddlewareCallbacks,
		States: {
			MiddlewaresSet: boolean,
		},
		Self: RequestDef,
	},
}

type BindingDef = {
	Name: string,
	Type: "RemoteFunction" | "Request",
	UnBind: (self: BindingDef) -> (),
}

--Context Middleware type
export type Context = {
	Data: {},
	StartTime: number,
}

--Callback returned by middleware
export type Callback = (Context, Player, ...any) -> any

--GlobalMiddleware type
type GlobalMiddlewareDefinition = { Factory: (Middleware.MiddlewareType, ...any) -> any, Args: { any } }

--Type of stored GlobalMiddlewares
type GlobalMiddlewareDefinitions = { [string | number]: GlobalMiddlewareDefinition }
type GlobalMiddlewareCallbacks = { [string | number]: Middleware.MiddlewareCallback }

--Module types
export type LoggerType = typeof(Logger)
export type MiddlewareModule = typeof(Middleware)

--NetworkerServer type
export type NetworkerServer = {
	Middleware: MiddlewareModule,
	Logger: LoggerType,
	Settings: {
		ClientToServerFunction: boolean,
		FirstGlobalMiddleware: boolean,
		Logging: boolean,
		PcallMiddlewares: boolean,
		WaitTimeout: number,
	},
	Init: (self: NetworkerServer) -> boolean,
	Start: (self: NetworkerServer) -> (),
	IsStarted: () -> boolean,
	IsRegistered: (self: NetworkerServer, name: string, t: "RemoteEvent" | "RemoteFunction" | "Request") -> boolean?,
	RegisterEvent: (name: string) -> RemoteEventDef?,
	RegisterUnreliable: (name: string) -> UnreliableDef?,
	RegisterFunction: (name: string) -> RemoteFunctionDef?,
	RegisterRequest: (name: string, errorInfo: string?) -> RequestDef?,
	SetGlobalMiddlewares: (GlobalMiddlewares: GlobalMiddlewareDefinitions) -> (),
	GetEvent: (name: string) -> RemoteEventDef?,
	WaitForEvent: (self: NetworkerServer, name: string) -> RemoteEventDef?,
	GetUnreliable: (name: string) -> UnreliableDef?,
	WaitForUnreliable: (self: NetworkerServer, name: string) -> UnreliableDef?,
	GetFunction: (name: string) -> RemoteFunctionDef?,
	WaitForFunction: (self: NetworkerServer, name: string) -> RemoteFunctionDef?,
	GetRequest: (name: string) -> RequestDef?,
	WaitForRequest: (self: NetworkerServer, name: string) -> RequestDef?,
}

local Network = {
	Middleware = Middleware,
	Logger = Logger,
	Settings = {
		ClientToServerFunction = false,
		FirstGlobalMiddleware = true,
		Logging = false,
		PcallMiddlewares = true,
		WaitTimeout = 3,
	},
}

local Remotes: RemoteEventRegistry = {}
local Unreliables: UnreliableRegistry = {}
local RemoteFunctions: RemoteFunctionRegistry = {}
local Requests: RequestRegistry = {}

local References = {
	RemotesFolder = nil,
	EventsFolder = nil,
	FunctionsFolder = nil,
	RequestFolder = nil,
	RequestEvent = nil,
}

local GlobalMiddlewareDefinitions: GlobalMiddlewareDefinitions = {}

local INITIATED: boolean = false
local STARTED: boolean = false

local OncePerPlayerIndex: number = 1
local ExecutedPlayersByOnce: {
	[number]: { [Player]: boolean },
} = {}

local function TypeToText(Instance: Instance?): "Unknown" | "RemoteEvent" | "RemoteFunction" | "Request"
	if typeof(Instance) ~= "Instance" and typeof(Instance) ~= "nil" then
		return "Unknown"
	end
	if typeof(Instance) == "nil" then
		return "Request"
	end

	if Instance:IsA("RemoteEvent") then
		return "RemoteEvent"
	elseif Instance:IsA("RemoteFunction") then
		return "RemoteFunction"
	end
	return "Unknown"
end

local function SetRemotesReference(Instance: Instance?): RemoteEventRegistry | RemoteFunctionRegistry | RequestRegistry
	local t = TypeToText(Instance)
	if t == "RemoteEvent" then
		return Remotes
	elseif t == "RemoteFunction" then
		return RemoteFunctions
	end
	return Requests
end

local function createGlobalMiddleware(definition: GlobalMiddlewareDefinition)
	local factory = definition.Factory
	return factory(Network.Middleware, table.unpack(definition.Args))
end

local function createGlobalMiddlewares(): GlobalMiddlewareCallbacks
	local globals = {}
	for name, definition in pairs(GlobalMiddlewareDefinitions) do
		globals[name] = createGlobalMiddleware(definition)
	end
	return globals
end

local function globalMiddlewares(remote: RemoteBase, context: Context, player: Player, ...: any): boolean?
	local remotes = SetRemotesReference(remote.Instance)
	local name = remote.Name
	local remoteInst = remotes[name]
	for index, definition in pairs(GlobalMiddlewareDefinitions) do
		if not remoteInst.GlobalMiddlewares[index] then
			remoteInst.GlobalMiddlewares[index] = createGlobalMiddleware(definition)
		end
	end
	local globals = remoteInst.GlobalMiddlewares
	local isArray = #globals > 0
	local pair
	if isArray then
		pair = ipairs
	else
		pair = pairs
	end

	for globalName, global in pair(globals) do
		if remote.DisabledGlobalMiddlewares[globalName] then
			continue
		end
		if Network.Settings.PcallMiddlewares then
			local called, ok, middleName = pcall(global, context, player, ...)

			if not called then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) middleware (%s) failed:\n%s"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName,
						ok
					),
					Network.Settings.Logging
				)
				return
			elseif not ok then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) middleware (%s) failed"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName
					),
					Network.Settings.Logging
				)
				return
			end
		else
			local ok, middleName = global(context, player, ...)

			if not ok then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) GlobalMiddleware (%s) failed"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName
					),
					Network.Settings.Logging
				)
				return
			end
		end
	end
	return true
end

local function normalMiddlewares(remote: RemoteBase, context: Context, player: Player, ...: any): boolean?
	local remotes = SetRemotesReference(remote.Instance)
	const name = remote.Name
	local remoteInst = remotes[name]
	for _, middleware in ipairs(remoteInst.Middlewares) do
		if Network.Settings.PcallMiddlewares then
			local called, ok, middleName = pcall(middleware, context, player, ...)

			if not called then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) middleware (%s) failed:\n%s"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName,
						ok
					),
					Network.Settings.Logging
				)
				return
			elseif not ok then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) middleware (%s) failed"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName
					),
					Network.Settings.Logging
				)
				return
			end
		else
			local ok, middleName = middleware(context, player, ...)

			if not ok then
				if not middleName then
					middleName = ""
				end
				Network.Logger.Warn(
					("[Networker][%s] %s's (%s) middleware (%s) failed"):format(
						player.Name,
						remote.Name,
						TypeToText(remote.Instance),
						middleName
					),
					Network.Settings.Logging
				)
				return
			end
		end
	end
	return true
end

local function RunMiddlewares(remote: RemoteBase, player: Player, ...: any): Context?
	local context: Context = {
		Data = {},
		StartTime = os.clock(),
	}
	if not remote.Settings.UseGlobalMiddlewares then
		local ok = normalMiddlewares(remote, context, player, ...)
		if not ok then
			return
		end
		return context
	end
	if Network.Settings.FirstGlobalMiddleware then
		local success = globalMiddlewares(remote, context, player, ...)
		if not success then
			return
		end
		local ok = normalMiddlewares(remote, context, player, ...)
		if not ok then
			return
		end
	else
		local ok = normalMiddlewares(remote, context, player, ...)
		if not ok then
			return
		end

		local success = globalMiddlewares(remote, context, player, ...)
		if not success then
			return
		end
	end
	return context
end

local function RunCallback(
	remote: RemoteBase,
	player: Player,
	callback: Callback,
	errorInfo: string?,
	...: any
): (boolean, any)
	local name = remote.Name
	local context = RunMiddlewares(remote, player, ...)
	if not context then
		return false, nil
	end

	local success, result = pcall(callback, context, player, ...)
	if not success then
		result = errorInfo or ""
		Network.Logger.Warn(
			("[Networker][%s] %s (%s) failed:\n%s"):format(player.Name, name, TypeToText(remote.Instance), result),
			Network.Settings.Logging
		)
	end
	return success, result
end

function Network:Init(): boolean
	assert(RunService:IsServer(), "NetworkerServer can only be created on the server")
	if INITIATED then
		self.Logger.Warn("[Networker] Networker cannot be initialized multiple times", self.Settings.Logging)
		return true
	end
	References.RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not References.RemotesFolder then
		References.RemotesFolder = Instance.new("Folder")
		References.RemotesFolder.Name = "Remotes"
		References.RemotesFolder.Parent = ReplicatedStorage
	end
	References.EventsFolder = References.RemotesFolder:FindFirstChild("Events")
	if not References.EventsFolder then
		References.EventsFolder = Instance.new("Folder")
		References.EventsFolder.Name = "Events"
		References.EventsFolder.Parent = References.RemotesFolder
	end
	References.UnreliablesFolder = References.RemotesFolder:FindFirstChild("Unreliables")
	if not References.UnreliablesFolder then
		References.UnreliablesFolder = Instance.new("Folder")
		References.UnreliablesFolder.Name = "Unreliables"
		References.UnreliablesFolder.Parent = References.RemotesFolder
	end
	References.FunctionsFolder = References.RemotesFolder:FindFirstChild("Functions")
	if not References.FunctionsFolder then
		References.FunctionsFolder = Instance.new("Folder")
		References.FunctionsFolder.Name = "Functions"
		References.FunctionsFolder.Parent = References.RemotesFolder
	end
	References.RequestFolder = References.RemotesFolder:FindFirstChild("Requests")
	if not References.RequestFolder then
		References.RequestFolder = Instance.new("Folder")
		References.RequestFolder.Name = "Requests"
		References.RequestFolder.Parent = References.RemotesFolder
	end
	References.RequestEvent = References.RequestFolder:FindFirstChild("RequestEvent")
	if not References.RequestEvent then
		References.RequestEvent = Instance.new("RemoteEvent")
		References.RequestEvent.Name = "RequestEvent"
		References.RequestEvent.Parent = References.RequestFolder
	end
	INITIATED = true
	return true
end

function Network:Start(): ()
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if self.IsStarted() then
		self.Logger.Warn("[Networker] Networker cannot be run multiple times", self.Settings.Logging)
		return
	end
	STARTED = true
	self.Middleware:Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, v in pairs(ExecutedPlayersByOnce) do
			if v[player] then
				v[player] = nil
			end
		end
	end)

	References.RequestEvent.OnServerEvent:Connect(function(player: Player, name: string, requestId: number, ...: any)
		if not Requests[name] then
			References.RequestEvent:FireClient(player, requestId, false)
			return
		end

		local request = Requests[name]

		local success, result =
			RunCallback(request.Self, player, request.Instance.Callback, request.Instance.Error, ...)
		References.RequestEvent:FireClient(player, requestId, success, result)
	end)
end

function Network.IsStarted(): boolean
	if STARTED then
		return true
	end
	return false
end

function Network:IsRegistered(name: string, t: "RemoteEvent" | "RemoteFunction" | "Request"): boolean?
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if not self.IsStarted() then
		warn("Networker didn't launch. Call Network:Start() first.")
		return
	end
	local remotes
	if not t then
		self.Logger.Warn(
			("[Networker] Type is not specified and %s cant be deleted"):format(name),
			self.Settings.Logging
		)
		return
	end
	if t == "RemoteEvent" then
		remotes = self.Remotes
	elseif t == "RemoteFunction" then
		remotes = self.RemoteFunctions
	elseif t == "Request" then
		remotes = self.Requests
	else
		self.Logger.Warn(("[Networker] %s Type is wrong"):format(name), self.Settings.Logging)
		return
	end
	local remote = remotes[name]
	if not remote then
		return false
	end
	return true
end

local RemoteEvent = {}

RemoteEvent.__index = RemoteEvent

function Network.RegisterEvent(name: string): RemoteEventDef?
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if not Network.IsStarted() then
		warn("Networker didn't launch. Call Network:Start() first.")
		return
	end
	if Remotes[name] then
		Network.Logger.Warn(("[Networker] Remote '%s' already exists."):format(name), Network.Settings.Logging)
		return
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = References.EventsFolder
	local self = setmetatable({}, RemoteEvent)
	self.Name = name
	self.Instance = remote
	self.DisabledGlobalMiddlewares = {}
	self.Settings = {
		UseGlobalMiddlewares = true,
	}

	Remotes[name] = {
		Instance = remote,
		Middlewares = {},
		GlobalMiddlewares = createGlobalMiddlewares(),
		States = {
			MiddlewaresSet = false,
		},
		Self = self,
	}
	return self
end

function Network.RegisterUnreliable(name: string): UnreliableDef?
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if not Network.IsStarted() then
		warn("Networker didn't launch. Call Network:Start() first.")
		return
	end
	if Unreliables[name] then
		Network.Logger.Warn(("[Networker] Unreliable '%s' already exists."):format(name), Network.Settings.Logging)
		return
	end
	local unreliable = Instance.new("UnreliableRemoteEvent")
	unreliable.Name = name
	unreliable.Parent = References.UnreliablesFolder
	local self = setmetatable({}, RemoteEvent)
	self.Name = name
	self.Instance = unreliable
	self.DisabledGlobalMiddlewares = {}
	self.Settings = {
		UseGlobalMiddlewares = true,
	}

	Remotes[name] = {
		Instance = unreliable,
		Middlewares = {},
		GlobalMiddlewares = createGlobalMiddlewares(),
		States = {
			MiddlewaresSet = false,
		},
		Self = self,
	}
	return self
end

--Functions for RemoteEvents

function RemoteEvent.Connect(self: RemoteEventDef | UnreliableDef, callback: Callback): RBXScriptConnection
	local remote = self.Instance
	local connection
	connection = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local _success, _result = RunCallback(self, player, callback, nil, ...)
	end)
	return connection
end

function RemoteEvent.Once(self: RemoteEventDef | UnreliableDef, callback: Callback): RBXScriptConnection?
	local remote = self.Instance
	local connection
	connection = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local success, _result = RunCallback(self, player, callback, nil, ...)
		if success then
			connection:Disconnect()
		end
	end)
	return connection
end

function RemoteEvent.OncePlayer(
	self: RemoteEventDef | UnreliableDef,
	approvedPlayer: Player,
	callback: Callback
): RBXScriptConnection?
	local remote = self.Instance
	local connection
	connection = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if player == approvedPlayer then
			local success, _result = RunCallback(self, player, callback, nil, ...)
			if success then
				connection:Disconnect()
			end
		end
	end)
	return connection
end

function RemoteEvent.OncePerPlayer(self: RemoteEventDef | UnreliableDef, callback: Callback): RBXScriptConnection
	local functionIndex = OncePerPlayerIndex
	OncePerPlayerIndex += 1
	ExecutedPlayersByOnce[functionIndex] = {}
	local executedTable = ExecutedPlayersByOnce[functionIndex]
	local remote = self.Instance
	local connection
	connection = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if not executedTable[player] then
			local success, _result = RunCallback(self, player, callback, nil, ...)
			if success then
				executedTable[player] = true
			end
		end
	end)
	return connection
end

function RemoteEvent.FireClient(self: RemoteEventDef | UnreliableDef, player: Player, ...: any): ()
	local remote = self.Instance
	remote:FireClient(player, ...)
end

function RemoteEvent.FireAllClients(self: RemoteEventDef | UnreliableDef, ...: any): ()
	local remote = self.Instance
	remote:FireAllClients(...)
end

function RemoteEvent.FireExcept(self: RemoteEventDef | UnreliableDef, players: { Player }, ...: any): ()
	for _, player in ipairs(players) do
		local remote = self.Instance
		remote:FireClient(player, ...)
	end
end

--Functions for RemoteFunctions

local RemoteFunction = {}

RemoteFunction.__index = RemoteFunction

function Network.RegisterFunction(name: string): RemoteFunctionDef?
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if not Network.IsStarted() then
		warn("Networker didn't launch. Call Network:Start() first.")
		return
	end
	if RemoteFunctions[name] then
		Network.Logger.Warn(("[Networker] RemoteFunction '%s' already exists."):format(name), Network.Settings.Logging)
		return
	end
	local remoteFunction = Instance.new("RemoteFunction")
	remoteFunction.Name = name
	remoteFunction.Parent = References.FunctionsFolder
	local self = setmetatable({}, RemoteFunction)
	self.Name = name
	self.Instance = remoteFunction
	self.DisabledGlobalMiddlewares = {}
	self.Settings = {
		UseGlobalMiddlewares = true,
	}
	RemoteFunctions[name] = {
		Instance = remoteFunction,
		Middlewares = {},
		GlobalMiddlewares = createGlobalMiddlewares(),
		States = {
			MiddlewaresSet = false,
		},
		Self = self,
	}
	return self
end

function RemoteFunction.InvokeClient(self: RemoteFunctionDef, player: Player, ...: any): (boolean?, any?)
	if not Network.Settings.ClientToServerFunction then
		warn("The Client to Server option is disabled. Consider enabling it as it is dangerous!!!")
		return
	end
	local remoteFunction = self.Instance
	return remoteFunction:InvokeClient(player, ...)
end

--Functions for Requests

local Request = {}

Request.__index = Request

function Network.RegisterRequest(name: string, errorInfo: string?): RequestDef?
	if not INITIATED then
		warn("[Networker] Networker is not initialized. Call Network:Init() first.")
		return
	end
	if not Network.IsStarted() then
		warn("Networker didn't launch. Call Network:Start() first.")
		return
	end
	if Requests[name] then
		Network.Logger.Warn(("[Networker] Request '%s' already exists."):format(name), Network.Settings.Logging)
		return
	end

	local self = setmetatable({}, Request)
	self.Name = name
	self.DisabledGlobalMiddlewares = {}
	self.Settings = {
		UseGlobalMiddlewares = true,
	}
	Requests[name] = {
		Instance = {
			Callback = nil,
			Error = errorInfo,
		},
		Middlewares = {},
		GlobalMiddlewares = createGlobalMiddlewares(),
		States = {
			MiddlewaresSet = false,
		},
		Self = self,
	}
	return self
end

--Functions for RemoteFunctions, Requests

local Binding = {}

Binding.__index = Binding

local function Bind(self: RemoteBase, callback: Callback): BindingDef
	local Type = TypeToText(self.Instance)
	if Type == "RemoteFunction" then
		local remote = self.Instance
		remote.OnServerInvoke = function(player: Player, ...: any)
			local success, result = RunCallback(self, player, callback, nil, ...)

			return success, result
		end
	elseif Type == "Request" then
		Requests[self.Name].Instance.Callback = callback
	end
	local bindingSelf = setmetatable({}, Binding)
	bindingSelf.Name = self.Name
	bindingSelf.Type = Type
	return bindingSelf
end

local function UnBind(self: BindingDef): ()
	if self.Type == "RemoteFunction" then
		local instance = RemoteFunctions[self.Name].Instance
		instance.OnServerInvoke = nil
	else
		local instance = Requests[self.Name].Instance
		instance.Callback = nil
	end
end

RemoteFunction.Bind = Bind
Request.Bind = Bind
Binding.UnBind = UnBind

--Functions for RemoteEvents, RemoteFunctions, Requests

local function SetMiddlewares(self: RemoteBase, middlewares: { (any) -> Callback }): ()
	local remotes = SetRemotesReference(self.Instance)
	local name = self.Name
	local remoteInst = remotes[name]
	if not remoteInst.States.MiddlewaresSet then
		remoteInst.Middlewares = middlewares
		remoteInst.States.MiddlewaresSet = true
		return
	end
	Network.Logger.Warn(
		("[Networker] %s (%s) middlewares have already been set up"):format(self.Name, TypeToText(self.Instance)),
		Network.Settings.Logging
	)
end

RemoteEvent.SetMiddlewares = SetMiddlewares
RemoteFunction.SetMiddlewares = SetMiddlewares
Request.SetMiddlewares = SetMiddlewares

local function Destroy(self: RemoteBase): ()
	local remotes
	local Folder
	local Type
	local Instance = self.Instance
	local name = self.Name
	if typeof(Instance) == "Instance" and Instance:IsA("RemoteEvent") then
		remotes = Remotes
		Folder = References.EventsFolder
		Type = "RemoteEvent"
	elseif typeof(Instance) == "Instance" and Instance:IsA("RemoteFunction") then
		remotes = RemoteFunctions
		Folder = References.FunctionsFolder
		Type = "RemoteFunction"
	elseif typeof(Instance) == "table" then
		remotes = Requests
		Type = "Request"
	else
		Network.Logger.Warn(("[Networker] %s Type is wrong"):format(name), Network.Settings.Logging)
		return
	end

	remotes[name] = nil
	table.clear(self)
	setmetatable(self, nil)
	if Folder then
		local event = Folder:FindFirstChild(name)
		if event then
			event:Destroy()
		end
	end
	Network.Logger.Print(("[Networker] %s (%s) deleted"):format(name, Type), Network.Settings.Logging)
end

RemoteEvent.Destroy = Destroy
RemoteFunction.Destroy = Destroy
Request.Destroy = Destroy

---

local GlobalMiddlewaresSet = false

function Network.SetGlobalMiddlewares(GlobalMiddlewares: GlobalMiddlewareDefinitions): ()
	if not GlobalMiddlewaresSet then
		GlobalMiddlewareDefinitions = GlobalMiddlewares
		GlobalMiddlewaresSet = true
		return
	end

	Network.Logger.Warn("[Networker] GlobalMiddlewares have already been set up", Network.Settings.Logging)
end

function Network.GetEvent(name: string): RemoteEventDef?
	local event = nil

	if Remotes[name] then
		event = Remotes[name].Self
	else
		Network.Logger.Warn(("[Networker] %s (RemoteEvent) not finded"):format(name), Network.Settings.Logging)
	end

	return event
end

function Network.WaitForEvent(self: NetworkerServer, name: string): RemoteEventDef?
	local event = nil
	local security = os.clock() + math.abs(self.Settings.WaitTimeout)
	while true do
		if security <= os.clock() then
			break
		end
		event = self.GetEvent(name)
		if event ~= nil then
			break
		end
		task.wait(0.1)
	end
	return event
end

function Network.GetUnreliable(name: string): UnreliableDef?
	local event = nil

	if Unreliables[name] then
		event = Unreliables[name].Self
	else
		Network.Logger.Warn(("[Networker] %s (Unreliable) not finded"):format(name), Network.Settings.Logging)
	end

	return event
end

function Network.WaitForUnreliable(self: NetworkerServer, name: string): UnreliableDef?
	local event = nil
	local security = os.clock() + math.abs(self.Settings.WaitTimeout)
	while true do
		if security <= os.clock() then
			break
		end
		event = self.GetUnreliable(name)
		if event ~= nil then
			break
		end
		task.wait(0.1)
	end
	return event
end

function Network.GetFunction(name: string): RemoteFunctionDef?
	local remoteFunction = nil

	if RemoteFunctions[name] then
		remoteFunction = RemoteFunctions[name].Self
	else
		Network.Logger.Warn(("[Networker] %s (RemoteFunction) not finded"):format(name), Network.Settings.Logging)
	end

	return remoteFunction
end

function Network.WaitForFunction(self: NetworkerServer, name: string): RemoteFunctionDef?
	local remoteFunction = nil
	local security = os.clock() + math.abs(self.Settings.WaitTimeout)
	while true do
		if security <= os.clock() then
			break
		end
		remoteFunction = self.GetEvent(name)
		if remoteFunction ~= nil then
			break
		end
		task.wait(0.1)
	end
	return remoteFunction
end

function Network.GetRequest(name: string): RequestDef?
	local request = nil

	if Requests[name] then
		request = Requests[name].Self
	else
		Network.Logger.Warn(("[Networker] %s (Request) not finded"):format(name), Network.Settings.Logging)
	end

	return request
end

function Network.WaitForRequest(self: NetworkerServer, name: string): RequestDef?
	local request = nil
	local security = os.clock() + math.abs(self.Settings.WaitTimeout)
	while true do
		if security <= os.clock() then
			break
		end
		request = self.GetEvent(name)
		if request ~= nil then
			break
		end
		task.wait(0.1)
	end
	return request
end

return Network :: NetworkerServer
