--@name wgui/e/buttonCircle


-- Создание класса элемента
local BaseElement = wgui.registred.base
local Element = class( "osu/wgui/buttonCircle", BaseElement )
Element.static.elementName = "buttonCircle"


-- Инитиализация
Element.initialize = function( self )
    BaseElement.initialize( self, Element.static.elementName )

    self.data.colors.fill = table.rgba( self.data.palette.button )
end


-- Функция просчета цвета
Element.sysRecalculateColors = function( self )
    self.data.colors.fill.r = math.lerp( self.data.transition, self.data.palette.button.r, self.data.palette.button_hover.r )
    self.data.colors.fill.g = math.lerp( self.data.transition, self.data.palette.button.g, self.data.palette.button_hover.g )
    self.data.colors.fill.b = math.lerp( self.data.transition, self.data.palette.button.b, self.data.palette.button_hover.b )
    self.data.colors.fill.a = math.lerp( self.data.transition, self.data.palette.button.a, self.data.palette.button_hover.a )
end


-- Установка размера
Element.setSize = function( self, size )
    self:sysValidate()
    checkType( size, "number" )

    self.data.sizeLocal.w = size
    self.data.sizeLocal.h = size

    self:sysRecalculate()
end


-- Хитскан функция
Element.hitscan = function( self, x, y )
    if self.data.hitbox.left >= self.data.hitbox.right or self.data.hitbox.top >= self.data.hitbox.bottom then return false end
    if not ( x >= self.data.hitbox.left and x <= self.data.hitbox.right and y >= self.data.hitbox.top and y <= self.data.hitbox.bottom ) then return false end

    return ( self.data.sizeGlobal.w / 2 ) > math.sqrt( 
        math.pow( ( self.data.positionGlobal.x + self.data.sizeGlobal.w / 2 ) - x, 2 ) + 
        math.pow( ( self.data.positionGlobal.y + self.data.sizeGlobal.w / 2 ) - y, 2 )
    )
end


-- Функция отрисовки элемента
Element.paint = function( self )
    render.setRGBA( self.data.colors.fill.r, self.data.colors.fill.g, self.data.colors.fill.b, self.data.colors.fill.a )
    render.drawFilledCircle( self.data.positionGlobal.x + self.data.sizeGlobal.w / 2, self.data.positionGlobal.y + self.data.sizeGlobal.w / 2, self.data.sizeGlobal.w / 2 )
end


-- Возвращаем класс элемента
return Element
