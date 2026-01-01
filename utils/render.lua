--@name osu/u/render

render.acb = function( mat, url, width, height, layout )
    if layout then layout( 0, 0, 1024, 1024 ) end
end

render.cachedMaterials = {}
render.createCachedMaterial = function( url, callback )
    if render.cachedMaterials[ url ] then
        return render.cachedMaterials[ url ]
    end

    render.cachedMaterials[ url ] = render.createMaterial( url, callback )
    return render.cachedMaterials[ url ]
end
