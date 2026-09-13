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
    
    osu.state = OSUSTATE.NONE
    osu.states = {}

    for _, state in pairs( requiredir( "./states/" ) ) do
        osu.states[ state.id ] = state.func
    end

    osu.e = {}
    osu.maps = {}

    osu.sound = {}
    osu.sound.bass = nil
    osu.sound.oldfft = {}
    osu.sound.fft = {}

    -- Элементы (база)
    osu.e.renderSpace = wgui.createRenderSpace( RENDERSPACE.SCREEN )
    osu.e.renderSpace:setScreen( chip():getLinkedComponents()[ 1 ] )

    osu.e.background = wgui.create( "panel", osu.e.renderSpace )
    osu.e.background:setSize( osu.e.renderSpace.data.sizeGlobal.w, osu.e.renderSpace.data.sizeGlobal.h )
    osu.e.background:setHitIgnore( true )

    osu.e.background.offsetMax = 100
    osu.e.background.offsetX = 0
    osu.e.background.offsetY = 0

    osu.e.background.alpha = 255
    osu.e.background.alphaNew = 255
    osu.e.background.alphaOld = 255
    osu.e.background.alphaTime = 0
    osu.e.background.setAlpha = function( self, alpha )
        self.alphaTime = timer.curtime()
        self.alphaNew = math.round( alpha )
    end
    
    osu.e.background.setValueOld = osu.e.background.setValue
    osu.e.background.setValue = function( self, value )
        local _, valueType = checkType( value, { "Material", "string" } )

        if valueType == "Material" then
            self:setValueOld( value )
            return
        end
        
        self:setValueOld( render.createCachedMaterial( value, render.acb ) )
    end

    osu.e.background.paint = function( self )
        render.setRGBA( 255, 255, 255, 255 )

        if self.data.value ~= nil then
            render.setMaterial( self.data.value )
        end

        render.drawTexturedRectFast( 
            self.data.positionGlobal.x + osu.e.background.offsetX - osu.e.background.offsetMax, 
            self.data.positionGlobal.y + osu.e.background.offsetY - osu.e.background.offsetMax, 
            self.data.sizeGlobal.w + osu.e.background.offsetMax * 2, 
            self.data.sizeGlobal.h + osu.e.background.offsetMax * 2
        )

        if self.alpha ~= self.alphaNew then
            self.alpha = math.round( self.alphaOld + ( self.alphaNew - self.alphaOld ) * math.clamp( timer.curtime() - self.alphaTime, 0, 1 ) )
        end

        render.setRGBA( 0, 0, 0, self.alpha )
        render.drawRectFast( self.data.positionGlobal.x, self.data.positionGlobal.y, self.data.sizeGlobal.w, self.data.sizeGlobal.h )
    end

    osu.e.renderSpace.events.system[ WGUIEVENTS.CURSORMOVED ] = function( self, cx, cy )
        osu.e.background.offsetX = ( ( self.data.sizeGlobal.w / 2 ) - cx ) / ( self.data.sizeGlobal.w / 2 ) * osu.e.background.offsetMax
        osu.e.background.offsetY = ( ( self.data.sizeGlobal.h / 2 ) - cy ) / ( self.data.sizeGlobal.h / 2 ) * osu.e.background.offsetMax
    end


    osu.e.state = wgui.create( "panel", osu.e.renderSpace )
    osu.e.state:setSize( osu.e.renderSpace.data.sizeGlobal.w, osu.e.renderSpace.data.sizeGlobal.h )
    osu.e.state.data.colors.fill.a = 0


    osu.e.overlay = wgui.create( "panel", osu.e.renderSpace )
    osu.e.overlay:setSize( osu.e.renderSpace.data.sizeGlobal.w, osu.e.renderSpace.data.sizeGlobal.h )
    osu.e.overlay:setHitIgnore( true )

    osu.e.overlay.cursor = {}
    osu.e.overlay.cursor.material = render.createCachedMaterial( "https://dl.dropbox.com/scl/fi/gydrm0dv2vls9wz3gl8ui/cursor.png?rlkey=qljtkqomdhwdvujusgi8554fa&st=e7898rrj", render.acb )
    osu.e.overlay.cursor.size = 100
    osu.e.overlay.cursor.trails = {}
    osu.e.overlay.cursor.trailsCount = 10

    osu.e.overlay.loading = {}
    osu.e.overlay.loading.active = true
    osu.e.overlay.loading.material = render.createCachedMaterial( "https://dl.dropbox.com/scl/fi/w442sty2q6kg5twr64ynq/loading.png?rlkey=802cop1d89s6xgfce9wppax4f&st=b4z433i0", render.acb )

    osu.e.overlay.paint = function( self )
        if self.loading.active then
            render.setMaterial( self.loading.material )
            render.setRGBA( 155, 155, 155, 255 )
            render.drawTexturedRectRotatedFast( 
                self.data.positionGlobal.x + self.data.sizeGlobal.w - 64, 
                self.data.positionGlobal.y + self.data.sizeGlobal.h - 64, 
                math.sin( timer.curtime() * 8 ) * 2 + 64, 
                math.sin( timer.curtime() * 8 ) * 2 + 64, 
                timer.curtime() * -60
            )
        end

        render.setMaterial( self.cursor.material )

        for t = 1, self.cursor.trailsCount do
            if not self.cursor.trails[ t ] then break end

            local size = self.cursor.size * ( 1 - t / self.cursor.trailsCount )

            render.setRGBA( 255, 255, 255, ( 1 - t / self.cursor.trailsCount ) * 255 )
            render.drawTexturedRectFast( 
                self.cursor.trails[ t ].x - size / 2, 
                self.cursor.trails[ t ].y - size / 2, 
                size,
                size
            )
        end

        render.setRGBA( 255, 255, 255, 255 )
        render.drawTexturedRectFast( 
            self.data.renderSpace.cursor.position.x - self.cursor.size / 2, 
            self.data.renderSpace.cursor.position.y - self.cursor.size / 2, 
            self.cursor.size, 
            self.cursor.size
        )

        table.insert( self.cursor.trails, 1, { x = self.data.renderSpace.cursor.position.x, y = self.data.renderSpace.cursor.position.y } )
        table.remove( self.cursor.trails, self.cursor.trailsCount + 1 )
    end


    osu.setState = function( newstate )
        checkType( newstate, "number" )
        checkEnum( newstate, "OSUSTATE" )

        if osu.state == newstate then return end

        for _, child in pairs( osu.e.state.data.children ) do
            child:remove()
        end

        if newstate == OSUSTATE.NONE then return end

        osu.states[ newstate ]()
        osu.state = newstate
    end


    osu.setState( OSUSTATE.STARTMENU )
end


hook.add( "PermissionRequest", "PermissionRequest11", function()
    if not permissionRequestSatisfied() then return end
    initialize()
end )


net.receive( "ClientInitialized", function()
    setupPermissionRequest( { "enablehud", "bass.loadURL", "render.hud" }, "", true )
end )

