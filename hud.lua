local hud={}
local classes,ui
local icon_path='UI/Icon/MapNode/tex_icon_mapnode_box.png'
local vector3={'UnityEngine.Vector3'}
local colors={
  Chest={1,0.94,0.80},
  ChestWooden={1,0.79,0.57},
  ChestIron={0.78,0.87,0.92},
  ChestSilver={0.78,0.9,1},
  ChestGold={1,0.81,0.36},
  PuzzleChestItem={0.87,0.76,1},
}

local function vec2(g,x,y)
  return g.new(classes.Vector2,{'System.Single','System.Single'},x,y)
end

local function color(g,red,green,blue,alpha)
  return g.new(classes.Color,{'System.Single','System.Single','System.Single','System.Single'},red,green,blue,alpha)
end

local function active(g,object,value)
  g.invoke(object,'SetActive',{'System.Boolean'},value)
end

local function destroy(g,object)
  g.invoke(classes.Object,'Destroy',{'UnityEngine.Object'},object)
end

local function add(g,object,type_name)
  return g.invoke(object,'AddComponent',{'System.Type'},g.reflection_type(classes[type_name]))
end

local function attach(g,object,parent,x,y)
  local rect=g.invoke(object,'GetComponent',{'System.Type'},g.reflection_type(classes.RectTransform))
  g.invoke(rect,'SetParent',{'UnityEngine.Transform','System.Boolean'},parent,false)
  local anchor=vec2(g,x,y)
  g.invoke(rect,'set_anchorMin',{'UnityEngine.Vector2'},anchor)
  g.invoke(rect,'set_anchorMax',{'UnityEngine.Vector2'},anchor)
  return rect
end

local function request_icon(g)
  pcall(g.invoke,ui.loader,'LoadSprite',{'System.String','System.Boolean','Azur.Gameplay.UI.ELImageLoadType','System.Action'},
    icon_path,true,2,nil)
end

local function create(g)
  if not classes then
    local types={
      GameObject='UnityEngine', Object='UnityEngine', Canvas='UnityEngine', Font='UnityEngine',
      Resources='UnityEngine', RectTransform='UnityEngine', Screen='UnityEngine', Vector2='UnityEngine',
      Color='UnityEngine', Text='UnityEngine.UI', Outline='UnityEngine.UI', Image='UnityEngine.UI',
      LImage='Lens.Framework.UI',
    }
    local found={}
    for name,namespace in pairs(types) do found[name]=assert(g.find(namespace,name),namespace..'.'..name..' unavailable') end
    classes=found
  end
  local root=g.new(classes.GameObject,{'System.String'},'AzurLua_ChestMasterHUD')
  ui={root=root,markers={},colors={},visible=false,icon_poll=0}
  local ok,err=pcall(function()
    active(g,root,false)
    local canvas=add(g,root,'Canvas')
    g.invoke(canvas,'set_renderMode',{'UnityEngine.RenderMode'},0)
    g.invoke(canvas,'set_sortingOrder',{'System.Int32'},29810)
    g.invoke(classes.Object,'DontDestroyOnLoad',{'UnityEngine.Object'},root)
    ui.transform=g.invoke(root,'get_transform',{})
    local font_ok,font=pcall(g.invoke,classes.Font,'CreateDynamicFontFromOSFont',{'System.String','System.Int32'},'Microsoft YaHei',16)
    ui.owns_font=font_ok and font~=nil
    ui.font=ui.owns_font and font or assert(g.invoke(classes.Resources,'GetBuiltinResource',
      {'System.Type','System.String'},g.reflection_type(classes.Font),'LegacyRuntime.ttf'),'UI font unavailable')
    for kind,rgb in pairs(colors) do ui.colors[kind]=color(g,rgb[1],rgb[2],rgb[3],1) end
    ui.outline=color(g,0.08,0.05,0.02,0.96)
    ui.outline_distance=vec2(g,1,-1)
    local source=g.new(classes.GameObject,{'System.String'},'ChestMasterSpriteSource')
    g.invoke(g.invoke(source,'get_transform',{}),'SetParent',{'UnityEngine.Transform','System.Boolean'},ui.transform,false)
    ui.loader=add(g,source,'LImage')
    g.invoke(ui.loader,'set_raycastTarget',{'System.Boolean'},false)
    g.invoke(ui.loader,'set_color',{'UnityEngine.Color'},color(g,1,1,1,0))
    request_icon(g)
  end)
  if not ok then
    hud.clear(g)
    error(err)
  end
end

local function marker(g)
  local object=g.new(classes.GameObject,{'System.String'},'ChestMasterMarker')
  local image_object
  local ok,value=pcall(function()
    local text=add(g,object,'Text')
    local rect=attach(g,object,ui.transform,0.5,0.5)
    g.invoke(text,'set_font',{'UnityEngine.Font'},ui.font)
    g.invoke(text,'set_alignment',{'UnityEngine.TextAnchor'},3)
    g.invoke(text,'set_raycastTarget',{'System.Boolean'},false)
    local outline=add(g,object,'Outline')
    g.invoke(outline,'set_effectColor',{'UnityEngine.Color'},ui.outline)
    g.invoke(outline,'set_effectDistance',{'UnityEngine.Vector2'},ui.outline_distance)
    image_object=g.new(classes.GameObject,{'System.String'},'ChestMasterIcon')
    local image=add(g,image_object,'Image')
    local icon_rect=attach(g,image_object,rect,0,0.5)
    g.invoke(image,'set_preserveAspect',{'System.Boolean'},true)
    g.invoke(image,'set_raycastTarget',{'System.Boolean'},false)
    active(g,image_object,false)
    return {object=object,text=text,rect=rect,image_object=image_object,image=image,icon_rect=icon_rect,visible=true}
  end)
  if not ok then
    if image_object then destroy(g,image_object) end
    destroy(g,object)
    error(value)
  end
  return value
end

local function refresh_icon(g)
  ui.icon_poll=ui.icon_poll+1
  if ui.icon_poll%6~=1 then return end
  local sprite=g.invoke(ui.loader,'get_sprite',{})
  if sprite and g.invoke(classes.Object,'op_Implicit',{'UnityEngine.Object'},sprite) then
    local texture=g.invoke(sprite,'get_texture',{})
    if texture and g.invoke(classes.Object,'op_Implicit',{'UnityEngine.Object'},texture) then
      ui.sprite=sprite
      return
    end
  end
  ui.sprite=nil
  if ui.icon_poll%120==1 and ui.icon_poll>1 then request_icon(g) end
end

local function project(g,camera,position,width,height,scale)
  local viewport=g.invoke(camera,'WorldToViewportPoint',vector3,position)
  local x=(g.get(viewport,'x')-0.5)*width
  local y=(g.get(viewport,'y')-0.5)*height
  local z=g.get(viewport,'z')
  if not (math.abs(x)<math.huge and math.abs(y)<math.huge and math.abs(z)<math.huge) then return end
  local max_x=math.max(1,width/2-285*scale)
  local max_y=math.max(1,height/2-100*scale)
  if z>0 and math.abs(x)<=max_x and math.abs(y)<=max_y then
    return x,math.min(y+34*scale,max_y),''
  end
  if z<=0 then x,y=-x,-y end
  if math.abs(x)+math.abs(y)<0.001 then y=-1 end
  local sx,sy=math.abs(x)/max_x,math.abs(y)/max_y
  local arrow
  if sx>=sy then arrow=x<0 and '← ' or '→ '
  else arrow=y<0 and '↓ ' or '↑ ' end
  local shrink=math.max(sx,sy)
  return x/shrink,y/shrink,arrow
end

local function clear_at(placed,x,y,gap,scale)
  for _,point in ipairs(placed) do
    if math.abs(point.x-x)<90*scale and math.abs(point.y-y)<gap-0.1 then return false end
  end
  return true
end

local function place(placed,x,y,height,scale)
  local limit=math.max(1,height/2-100*scale)
  local gap=22*scale
  for offset=0,2*limit,gap do
    local above,below=y+offset,y-offset
    if above<=limit and clear_at(placed,x,above,gap,scale) then
      y=above
      break
    end
    if offset>0 and below>=-limit and clear_at(placed,x,below,gap,scale) then
      y=below
      break
    end
  end
  placed[#placed+1]={x=x,y=y}
  return y
end

local function update_marker(g,m,x,y,scale,label,kind)
  if not m.visible then active(g,m.object,true); m.visible=true end
  if m.scale~=scale then
    g.invoke(m.rect,'set_sizeDelta',{'UnityEngine.Vector2'},vec2(g,78*scale,24*scale))
    g.invoke(m.icon_rect,'set_sizeDelta',{'UnityEngine.Vector2'},vec2(g,20*scale,20*scale))
    g.invoke(m.icon_rect,'set_anchoredPosition',{'UnityEngine.Vector2'},vec2(g,-12*scale,0))
    g.invoke(m.text,'set_fontSize',{'System.Int32'},math.floor(15*scale+0.5))
    m.scale=scale
  end
  if m.sprite~=ui.sprite then
    g.invoke(m.image,'set_sprite',{'UnityEngine.Sprite'},ui.sprite)
    active(g,m.image_object,ui.sprite~=nil)
    m.sprite=ui.sprite
  end
  if not ui.sprite then label='▣ '..label end
  if m.label~=label then g.invoke(m.text,'set_text',{'System.String'},label); m.label=label end
  if m.kind~=kind then g.invoke(m.text,'set_color',{'UnityEngine.Color'},ui.colors[kind]); m.kind=kind end
  x,y=math.floor(x+0.5),math.floor(y+0.5)
  if m.x~=x or m.y~=y then
    g.invoke(m.rect,'set_anchoredPosition',{'UnityEngine.Vector2'},vec2(g,x,y))
    m.x,m.y=x,y
  end
end

function hud.hide(g)
  if ui and ui.visible then active(g,ui.root,false); ui.visible=false end
end

function hud.clear(g)
  if not ui then return end
  local old=ui
  ui=nil
  destroy(g,old.root)
  if old.owns_font then destroy(g,old.font) end
end

function hud.draw(g,camera,targets,px,py,pz,range)
  if not camera or #targets==0 then hud.hide(g); return 0,false end
  if not ui then create(g) end
  refresh_icon(g)
  local width=g.invoke(classes.Screen,'get_width',{})
  local height=g.invoke(classes.Screen,'get_height',{})
  local scale=math.max(0.75,math.min(1.75,height/1080))
  local shown,placed=0,{}
  local range_squared=range*range
  for _,c in ipairs(targets) do
    local distance=(c.x-px)^2+(c.y-py)^2+(c.z-pz)^2
    if distance<=range_squared then
      local x,y,arrow=project(g,camera,c.position,width,height,scale)
      if x then
        shown=shown+1
        local m=ui.markers[shown]
        if not m then m=marker(g); ui.markers[shown]=m end
        local label=arrow..math.floor(math.sqrt(distance)+0.5)..'m'
        update_marker(g,m,x,place(placed,x,y,height,scale),scale,label,c.kind.name)
      end
    end
  end
  for i=shown+1,#ui.markers do
    local m=ui.markers[i]
    if m.visible then active(g,m.object,false); m.visible=false end
  end
  if shown==0 then hud.hide(g)
  elseif not ui.visible then active(g,ui.root,true); ui.visible=true end
  return shown,ui.sprite~=nil
end

return hud
