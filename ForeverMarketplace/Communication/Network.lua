-- Forever Marketplace - the network channel.
-- A chat channel that addons use to reach each other across guilds: every player on the same side who runs
-- the addon is in it. Nothing is written there for people to read. It carries addon messages only, it is
-- kept out of the chat windows, and its join and leave notices are not shown.
--
-- The channel belongs to no single feature. Whatever travels between addons can use it; the marketplace
-- is its first user (CommunitySync.lua). It is joined only while something that needs it is turned on,
-- and left when nothing does.
--
-- Only this file touches the game's channel functions for it.
local _, ns = ...
local U = ns.U
local Id = ns.Identity

local Network = {}
ns.Network = Network

local BASE = "ForeverNetwork"
local SETTLE_SECONDS = 12          -- the game's own channels (General, Trade) take their numbers first
local RETRY_SECONDS = 30
local startedAt, lastTry, filtered = nil, 0, false
Network.wanted = false
Network.joins = 0                  -- attempts made, for /fm net

-- One channel per side: Alliance and Horde do not trade with each other.
function Network.channelName()
  local faction = Id.faction()
  return BASE .. ((faction == "Horde" and "H") or (faction == "Alliance" and "A") or "N")
end

-- The channel's number while the player is in it, or nil.
function Network.channelId()
  local id = U.num(U.try(rawget(_G, "GetChannelName"), Network.channelName()))
  if id and id > 0 then return id end
  return nil
end

function Network.isOurs(name)
  name = U.str(name)
  return name ~= nil and name:lower():find(BASE:lower(), 1, true) ~= nil
end

-- Takes the channel out of every chat window, so nothing in it is ever shown.
local function hide()
  local name = Network.channelName()
  local remove = rawget(_G, "ChatFrame_RemoveChannel")
  local util = rawget(_G, "ChatFrameUtil")
  if type(remove) ~= "function" and type(util) == "table" then remove = util.RemoveChannel end
  if type(remove) ~= "function" then return end
  local windows = U.num(rawget(_G, "NUM_CHAT_WINDOWS")) or 10
  for i = 1, windows do
    local frame = rawget(_G, "ChatFrame" .. i)
    if frame then pcall(remove, frame, name) end
  end
end

-- "Joined channel", "Left channel" and "X joined" for this channel are not shown.
local function noticeFilter(_, _, ...)
  for i = 1, select("#", ...) do
    local arg = select(i, ...)
    if type(arg) == "string" and not U.isSecret(arg) and arg:find(BASE, 1, true) then return true end
  end
  return false
end

local function installFilter()
  if filtered then return end
  local add = rawget(_G, "ChatFrame_AddMessageEventFilter")
  local util = rawget(_G, "ChatFrameUtil")
  if type(add) ~= "function" and type(util) == "table" then add = util.AddMessageEventFilter end
  if type(add) ~= "function" then return end
  filtered = true
  for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN",
      "CHAT_MSG_CHANNEL_LEAVE" }) do
    pcall(add, event, noticeFilter)
  end
end

local function join(now)
  lastTry = now
  Network.joins = Network.joins + 1
  installFilter()
  local name = Network.channelName()
  local temporary = rawget(_G, "JoinTemporaryChannel")      -- left at logout: nothing is saved in the game
  local ok = type(temporary) == "function" and pcall(temporary, name)
  if not ok then
    local byName = rawget(_G, "JoinChannelByName")
    if type(byName) == "function" then pcall(byName, name) end
  end
  local timer = rawget(_G, "C_Timer")
  if type(timer) == "table" and type(timer.After) == "function" then pcall(timer.After, 1, hide) end
end

local function leave()
  local fn = rawget(_G, "LeaveChannelByName")
  if type(fn) == "function" and Network.channelId() then pcall(fn, Network.channelName()) end
end

-- Says whether anything needs the channel. Leaving happens at once; joining happens in Network.maintain.
function Network.want(on, now)
  Network.wanted = on == true
  startedAt = startedAt or now
  if not Network.wanted then leave() end
end

-- Called every few seconds: joins when wanted and not in, and keeps the channel out of the chat windows.
function Network.maintain(now)
  if not Network.wanted then return end
  startedAt = startedAt or now
  if Network.channelId() then
    hide()
    return
  end
  if now - startedAt < SETTLE_SECONDS or now - lastTry < RETRY_SECONDS then return end
  join(now)
end

-- For the offline tests.
function Network.reset()
  startedAt, lastTry = nil, 0
  Network.wanted = false
  Network.joins = 0
end
