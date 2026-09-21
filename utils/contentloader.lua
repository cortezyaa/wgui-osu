--@name osu/u/contentloader

ContentLoader = class( "ContentLoader" )

local function onContentLoad( self, data, success, content )
    if success then
        self.storage[ data.key ] = content
    end

    if data.onloadf then
        data.onloadf( success, content )
    end
    
    self.queueNowRequests = self.queueNowRequests - 1

    if self.queueNowRequests == 0 and #self.queue <= 0 then
        self.onload( self.storage )
        self.onload = function() end -- 200
    end
end

ContentLoader.initialize = function( self )
    self.allowedTypes = { [ "http" ] = true, [ "httppost" ] = true, [ "bass" ] = true, [ "material" ] = true, [ "texture" ] = true }

    self.storage = {}

    self.queue = {}
    self.queueNowRequests = 0
    self.queueMaxRequests = 4
    
    while true do
        self.timer = "ContentLoader/" .. tostring( math.random( 11111, 99999 ) )
        if not timer.exists( self.timer ) then break end
    end

    timer.create( self.timer, 1, 0, function()
        if #self.queue <= 0 then return end
        if self.queueNowRequests >= self.queueMaxRequests then return end
        if not http.canRequest() then return end

        local data = self.queue[ 1 ]

        if data.type == "http" then
            http.get(
                data.url,
                ctype,
                function( body, length, headers, code )
                    onContentLoad( self, data, true, body )
                end,
                function( reason )
                    onContentLoad( self, data, false, reason )
                end,
                data.args[ 1 ]
            )
        elseif data.type == "httppost" then
            -- http.post
        elseif data.type == "bass" then
            local loadfunc = bass.loadFile
            local prefix = string.left( string.trim( data.url ), 5 )
	        if prefix == "http:" or prefix == "https" then
                loadfunc = bass.loadURL
            end
            loadfunc( data.url, data.args[ 1 ] or "", function( bassobj, err, errname )
                onContentLoad( self, data, isValid( bassobj ), isValid( bassobj ) and bassobj or errname )
            end )
        elseif data.type == "material" or data.type == "texture" then
            local arg1type = type( data.args[ 1 ] )
            local mat

            if arg1type == "Material" then
                mat = data.args[ 1 ]
            elseif arg1type == "function" then
                mat = data.args[ 1 ]()
            else
                mat = material.create( data.args[ 1 ] or "UnlitGeneric" )
            end
            
            mat:setTextureURL( 
                data.args[ 2 ] or "$basetexture", 
                data.url, 
                function( material, url, width, height, layout )
                    layout( 0, 0, 1024, 1024 )
                end,
                function( material, url )
                    onContentLoad( self, data, material ~= nil, material )
                end
            )
        end

        self.queueNowRequests = self.queueNowRequests + 1

        table.remove( self.queue, 1 )
    end )

    self.onload = function() end
end

ContentLoader.add = function( self, ctype, ckey, curl, ... )
    if not self.allowedTypes[ ctype ] then error( "ContentLoader / this type " .. tostring( ctype ) .. " is not allowed" ) end

    local data = {
        type = ctype,
        key = ckey,
        url = curl,
        args = { ... },
    }

    data.onload = function( func )
        data.onloadf = func
        return data
    end

    table.insert( self.queue, data )

    return data
end

return ContentLoader
