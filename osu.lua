--@name osu!
--@author cortez


if SERVER then
    if chip():isWeldedTo() and chip():isWeldedTo():getClass() == "starfall_screen" then
        chip():isWeldedTo():linkComponent( chip() )
        chip():setColor( Color( 255, 255, 255, 255 ) )
    else
        print( "Place the chip on the starfall screen" )
        -- chip():remove()
    end
    
    hook.add( "ClientInitialized", "osu:hook:ClientInitialized", function( ply )
        net.start( "ClientInitialized" )
        net.send( ply )
    end )
    
    return
end


--@include ././wgui/wgui.lua
--@includedir ./utils/
--@includedir ./wgui/
--@includedir ./states/

osu = osu or {}

function initialize()
    require( "./wgui/wgui.lua" )
    wgui.debug = true

    requiredir( "./utils/" )

    for _, elementClass in pairs( requiredir( "./wgui/" ) ) do
        local elementName = elementClass.static.elementName
        wgui.register( elementName, elementClass )
    end
    
    -- подключение состояний
    osu.state = OSUSTATE.NONE
    osu.states = {}

    for _, state in pairs( requiredir( "./states/" ) ) do
        osu.states[ state.id ] = state
    end
    
    -- звук и все, что с ним связано
    osu.sound = {}
    osu.sound.object = nil
    osu.sound.volume = 50 -- from 0 to 100
    osu.sound.volumeTarget = osu.sound.volume

    -- скин и курсор
    osu.skin = material.create( "UnlitGeneric", true )
    osu.cursor = {}
    osu.cursor.x = 0
    osu.cursor.y = 0
    osu.cursor.size = 16

    -- создаем новый ContentLoader
    osu.CL = ContentLoader:new()
    osu.CL:add( "texture", "skin", "https://raw.githubusercontent.com/cortezyaa/wgui-osu/refs/heads/main/assets/skin.png", osu.skin )

    -- таблица с картами
    osu.maps = {}

    -- таблица в которой будут храниться wgui элементы
    osu.e = {}

    -- оптимизэйшн?
    local math_min = math.min
    local math_max = math.max
    local math_abs = math.abs
    local math_lerp = math.lerp
    local math_clamp = math.clamp
    local render_setRGBA = render.setRGBA
    local render_setMaterial = render.setMaterial
    local render_drawRectFast = render.drawRectFast
    local render_drawTexturedRectFast = render.drawTexturedRectFast

    -- создание wgui/renderSpace
    osu.e.rs = wgui.createRenderSpace( RENDERSPACE.SCREEN )
    osu.e.rs:setScreen( chip():getLinkedComponents()[ 1 ] )
    osu.e.rs.data.div = nil

    local crx, cry, cursor_size, size
    local trailx, traily = {}, {}
    osu.e.rs.postdraw = function()
        if not osu.e.rs.data.div then
            osu.e.rs.data.div = 1024 / render.getResolution()
        end

        -- cursor
        cursor_size = osu.cursor.size
        render_setMaterial( osu.skin )

        for val = 1, 10 do
            if not trailx[ val ] then continue end

            size = cursor_size * ( val / 11 )
            osu.renderSkinPart( "trail", trailx[ val ] - size / 2, traily[ val ] - size / 2, size, size )
        end

        crx, cry = render.cursorPos()
        if crx then
            osu.cursor.x = crx
            osu.cursor.y = cry
        end
        
        render_setRGBA( 255, 255, 255, 255 )
        osu.renderSkinPart( "cursor", osu.cursor.x - cursor_size / 2, osu.cursor.y - cursor_size / 2, cursor_size, cursor_size )

        table.insert( trailx, osu.cursor.x )
        table.insert( traily, osu.cursor.y )

        if trailx[ 11 ] then
            table.remove( trailx, 1 )
            table.remove( traily, 1 )
        end
    end

    -- создание wgui background
    osu.e.background = wgui.create( "panel", osu.e.rs )
    osu.e.background:setSize( osu.e.rs.data.sizeGlobal.w, osu.e.rs.data.sizeGlobal.h )
    osu.e.background:setHitIgnore( true )


    -- ВОТ ЭТО ХУЕТА ПОЛНАЯ
                osu.e.background.data.m1 = material.create( "UnlitGeneric", true )
                osu.e.background.data.m2 = material.create( "UnlitGeneric", true )

                osu.getbgmat = function()
                    return osu.e.background.data.m2
                end

                osu.e.background.data.material_transition = true
                osu.e.background.data.material_time = timer.realtime()
                osu.e.background.data.material_old = value_old

                osu.e.background.swapMaterials = function( self )
                    self.data.material_transition = true
                    self.data.material_time = timer.realtime()
                end

    osu.e.background.data.flash = 0 -- from 0 to 1
    osu.e.background.data.offsetMax = 100
    osu.e.background.data.offsetX = 0
    osu.e.background.data.offsetY = 0


    local self_data, x, y, w, h, tr
    osu.e.background.paint = function( self )
        self_data = self.data

        x = self_data.positionGlobal.x + self_data.offsetX - self_data.offsetMax
        y = self_data.positionGlobal.y + self_data.offsetY - self_data.offsetMax
        w = self_data.sizeGlobal.w + self_data.offsetMax * 2
        h = self_data.sizeGlobal.h + self_data.offsetMax * 2
        
        if self_data.material_transition then
            tr = math_min( 1, ( timer.realtime() - self.data.material_time ) / 0.3 )

            render_setRGBA( 255, 255, 255, math_min( 255, 255 * tr ) )
            render_setMaterial( self_data.m2 )
            render_drawTexturedRectFast( x, y, w, h )

            render_setRGBA( 255, 255, 255, math_max( 0, 255 - 255 * tr ) )
            render_setMaterial( self_data.m1 )
            render_drawTexturedRectFast( x, y, w, h )

            if tr >= 1 then
                self_data.material_transition = false

                local m1 = self_data.m1
                local m2 = self_data.m2

                self_data.m1 = nil
                self_data.m2 = nil
                
                self_data.m1 = m2
                self_data.m2 = m1
            end
        else
            render_setRGBA( 255, 255, 255, 255 )
            render_setMaterial( self_data.m1 )
            render_drawTexturedRectFast( x, y, w, h )
        end

        render_setRGBA( 0, 0, 0, 230 - 30 * self_data.flash )
        render_drawRectFast( x, y, w, h )
    end

    local self_size, back_data
    osu.e.rs:addEvent( WGUIEVENTS.CURSORMOVED, function( self, cx, cy )
        self_size = self.data.sizeGlobal
        back_data = osu.e.background.data
        back_data.offsetX = ( ( self_size.w / 2 ) - cx ) / ( self_size.w / 2 ) * back_data.offsetMax
        back_data.offsetY = ( ( self_size.h / 2 ) - cy ) / ( self_size.h / 2 ) * back_data.offsetMax
    end )

    -- создание wgui state
    -- osu.e.state = wgui.create( "panel", osu.e.rs )
    -- osu.e.state:setSize( osu.e.rs.data.sizeGlobal.w, osu.e.rs.data.sizeGlobal.h )

    -- создание wgui overlay
    osu.e.overlay = wgui.create( "panel", osu.e.rs )
    osu.e.overlay:setSize( osu.e.rs.data.sizeGlobal.w, osu.e.rs.data.sizeGlobal.h )

    local rtime, ptime, vtime = timer.realtime(), timer.realtime(), timer.realtime()
    local dir
    osu.e.overlay.paint = function( self )
        rtime = timer.realtime()
        
        -- volume bar
        if osu.sound.volume ~= osu.sound.volumeTarget then
            dir = ( osu.sound.volumeTarget - osu.sound.volume ) / math_abs( osu.sound.volumeTarget - osu.sound.volume )
            osu.sound.volume = math_clamp( osu.sound.volume + math_min( math_abs( osu.sound.volumeTarget - osu.sound.volume ), 33 * ( rtime - ptime ) ) * dir, 0, 100 )

            render_setRGBA( 90, 90, 90, 255 )
            render_drawRectFast( 0, 1024 - 22, 1024 * osu.sound.volumeTarget / 100, 22 )

            render_setRGBA( 255, 255, 255, 255 )
            render_drawRectFast( 0, 1024 - 16, 1024 * osu.sound.volume / 100, 16 )

            if rtime - vtime >= 0.25 then
                vtime = rtime - ( rtime - vtime - 0.25 )
                
                if osu.sound.object then
                    osu.sound.object:setVolume( osu.sound.volume / 100 )
                end
            end

            if osu.sound.volume == osu.sound.volumeTarget then
                vtime = rtime
            end
        else
            if rtime - vtime <= 0.2 then
                local h = math_max( 0, 16 - 16 * ( rtime - vtime ) / 0.2 )

                render_setRGBA( 255, 255, 255, 255 )
                render_drawRectFast( 0, 1024 - h, 1024 * osu.sound.volume / 100, h )

                if osu.sound.object then
                    osu.sound.object:setVolume( osu.sound.volume / 100 )
                end
            end
        end

        ptime = rtime
    end

    -- volume hook
    hook.add( "MouseWheeled", "osu:hook:MouseWheeled", function( delta )
        if not osu.e.rs.cursor.enabled then return end
        osu.sound.volumeTarget = math.clamp( osu.sound.volumeTarget + ( delta / math.abs( delta ) ) * 5, 0, 100 )
    end )


    -- tests
    osu.CL:add( "texture", "bg1", "https://dl.dropboxusercontent.com/scl/fi/mmouwtwyk1kojrkrbca71/BG.jpg?rlkey=swah26zw9gv6fd4uuu1ehk1if&st=u2ewbbs3", osu.getbgmat )
        .onload( function( s, c ) 
            if not s then error( "osu / bg1 is not downloaded : " .. tostring( c ) ) end
            osu.e.background:swapMaterials()
        end )

    timer.simple( 5, function() 
        osu.CL:add( "texture", "bg2", "https://dl.dropbox.com/scl/fi/neq4ychmaxh12hl6s6n4t/full-cut.jpeg?rlkey=kdbg466lsiel8xc9jsw8pj2yk&st=4hmyo3zz", osu.getbgmat )
            .onload( function( s, c ) 
                if not s then error( "osu / bg2 is not downloaded : " .. tostring( c ) ) end
                osu.e.background:swapMaterials()
                timer.create( "swap", 5, 0, function() osu.e.background:swapMaterials() end )
            end )
    end )
    
    osu.CL:add( "bass", "music", "https://dl.dropbox.com/scl/fi/bd31ciyuabfakf3cnnqwl/Nightcore-Arcane-Full-Season-1-OST-Playlist.mp3?rlkey=13bk9sw79h01aejija16w3tsy&st=c7e7o949&dl=0", "3d noblock" )
        .onload( function( s, c )
            if not s then error( "osu / music is not downloaded : " .. tostring( c ) ) end
            osu.sound.object = c

            c:play()
            c:setPos( osu.e.rs:getScreen():getPos() )
            c:setFade( 500, 1000 )
            c:setVolume( osu.sound.volume / 100 )
            c:setLooping( true )
        end )
end


hook.add( "PermissionRequest", "PermissionRequest11", function()
    if not permissionRequestSatisfied() then return end
    initialize()
end )


net.receive( "ClientInitialized", function()
    setupPermissionRequest( { "enablehud", "bass.loadURL", "render.hud" }, "", true )
end )

