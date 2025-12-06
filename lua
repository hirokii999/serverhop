-- SERVICES
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService") -- Assumed to be available in this environment

-- CONFIGURATION ⚙️
local player = Players.LocalPlayer
local placeId = game.PlaceId
local maxPlayers = 4             -- Maximum players allowed in the target server
local requestTimeout = 0.5       -- Time to wait between API requests (prevents spam)

-- VARIABLES
local nextCursor = ""
local foundServer = nil
local currentPage = 0

print("🔍 Starting server search for PlaceID:", placeId)

-- Loop until a server is found or there are no more pages
while true do
    currentPage = currentPage + 1
    local url = ("https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=Asc&limit=100&cursor=%s"):format(placeId, nextCursor)
    print("Checking page #" .. currentPage)

    -- 1. HTTP Request (pcall for safety)
    local success, response = pcall(game.HttpGet, game, url)
    
    if not success or not response then
        warn("⚠️ Failed to retrieve server list or network error:", response or "nil")
        break -- Exit the loop on critical failure
    end

    -- 2. JSON Decoding (pcall for safety)
    local servers
    local decodeSuccess, decodedData = pcall(HttpService.JSONDecode, HttpService, response)
    
    if decodeSuccess then
        servers = decodedData
    else
        warn("⚠️ Failed to decode JSON response:", decodedData)
        break -- Exit the loop on decoding failure
    end

    -- 3. Loop through servers on the current page
    for _, server in ipairs(servers.data) do
        -- Check if the server is under the player limit AND is not the current server
        if server.playing <= maxPlayers and server.id ~= game.JobId then
            foundServer = server
            print(("✅ Found qualifying server: %s with %d players"):format(server.id, server.playing))
            break -- Found a server, exit the inner loop
        end
    end

    -- 4. Check exit conditions
    if foundServer then
        break -- Found a server, exit the outer loop
    end
    
    nextCursor = servers.nextPageCursor

    -- If there's no next cursor, we've checked all pages
    if not nextCursor then
        print("End of pages reached. No more servers to check.")
        break
    end
    
    -- Wait before the next request to prevent rate limiting
    task.wait(requestTimeout) 
end

-- Teleport Action
if foundServer then
    print("Teleporting to server:", foundServer.id)
    -- Wrap teleport in pcall, as it can fail (e.g., if server fills up)
    local tpSuccess, tpResult = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, placeId, foundServer.id, player)
    
    if not tpSuccess then
        warn("❌ Teleport failed:", tpResult)
    end
else
    warn("❌ No qualifying server found after checking all pages!")
end
