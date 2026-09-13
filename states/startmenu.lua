--@name osu/startmenu

local state = {}
state.id = OSUSTATE.STARTMENU

state.func = function()
    local testmat = render.createCachedMaterial( "https://dl.dropbox.com/scl/fi/mmouwtwyk1kojrkrbca71/BG.jpg?rlkey=swah26zw9gv6fd4uuu1ehk1if&st=u2ewbbs3", render.acb )

    osu.e.background:setValue( testmat )
    osu.e.background:setAlpha( 155 )


    local base = osu.e.state

    local osubutton = wgui.create( "buttonCircle", base )
    osubutton:setSize( 512, 512 )
    osubutton.material = render.createCachedMaterial( "https://raw.githubusercontent.com/cortezyaa/wgui-osu/refs/heads/main/assets/skin.png", render.acb )

    osubutton.paint = function( self )
        if osu.sound.bass and isValid( osu.sound.bass ) then
            osu.sound.bass:setPos( chip():getPos() )
            
            for key, value in pairs( osu.sound.bass:getFFT( 2 ) ) do
                osu.sound.fft[ key ] = math.max( value, ( value + ( osu.sound.fft[ key ] or 0 ) ) * 0.75 )
            end
        end

        local bounce = math.min( 1, ( osu.sound.fft[ 16 ] or 0 ) * 16 )

        local amount = 128 * 3
        local centerX = self.data.positionGlobal.x + self.data.sizeGlobal.w / 2
        local centerY = self.data.positionGlobal.y + self.data.sizeGlobal.h / 2

        local clr = math.min( 255, 200 + 55 * self.data.transition + 25 * bounce )
        render.setRGBA( clr, clr, clr, 255 )

        for line = 1, amount do
            if not osu.sound.fft[ 1 + line % 128 ] then continue end

            local mul = 238 + math.min( osu.sound.fft[ 1 + line % 128 ] * 200, 32 ) + bounce * 20

            render.drawLine(
                centerX - math.sin( math.rad( 180 / amount * line ) ) * mul,
                centerY - math.cos( math.rad( 180 / amount * line ) ) * mul,
                centerX + math.sin( math.rad( 180 / amount * line ) ) * mul,
                centerY + math.cos( math.rad( 180 / amount * line ) ) * mul
            )
        end
        

        osu.renderSkinPart( self.material, "logo", self.data.positionGlobal.x, self.data.positionGlobal.y, self.data.sizeGlobal.w, self.data.sizeGlobal.h )
        -- render.setMaterial( self.material )
        -- render.drawTexturedRect( self.data.positionGlobal.x, self.data.positionGlobal.y, self.data.sizeGlobal.w, self.data.sizeGlobal.h )

        osubutton:setPos( 256 + osu.e.background.offsetX / 2 - bounce * 20, 256 + osu.e.background.offsetY / 2 - bounce * 20 )
        osubutton:setSize( 512 + bounce * 40, 512 + bounce * 40 )
    end

    bass.loadURL( 
        "https://dl.dropbox.com/scl/fi/35doxrkoccptlo3l8oqd7/Teminite__Panda_Eyes_-_Highscore.mp3?rlkey=v17xblmyzc626ngl0hnkxvujp&st=9yldkkpt", 
        "3d noblock", 
        function( sound, err, errtxt )
            if sound then
                osu.sound.bass = sound
                sound:setFade( 500, 2500 )
                sound:setVolume( 1 )
            else
                osu.sound.bass = nil
                print(erortxt)
            end 
        end
    )

    timer.simple( 3, function() osu.e.overlay.loading.active = false end )
end

return state
