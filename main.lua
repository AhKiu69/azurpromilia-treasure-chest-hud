local mod={manages_status=true}
local hud=require('hud')
local api,elapsed,scan_elapsed,scene_id,targets,range,last_report,last_log,last_error,last_map_error
local scan_interval=1.1
local draw_interval=1/60
local kind_sig={'Lens.Gameplay.Modules.Azur.EWorldObjectType'}
local map_id_sig={'System.Int32','System.Int32'}
local int={'System.Int32'}
local vector3={'UnityEngine.Vector3'}
local chest_names={
  Chest='宝箱',
  ChestWooden='木质宝箱',
  ChestIron='铁质宝箱',
  ChestSilver='银质宝箱',
  ChestGold='金质宝箱',
  PuzzleChestItem='解谜宝箱',
}

local function xyz(g,p)
  return g.get(p,'x'),g.get(p,'y'),g.get(p,'z')
end

local function init(g)
  local object_type=assert(g.find('Lens.Gameplay.Modules.Azur','EWorldObjectType'),'world object types unavailable')
  local complete_state=assert(g.find('Azur.Gameplay.World.Service.Map','EObjectCompleteState'),'map status types unavailable')
  local kinds={}
  for name,label in pairs(chest_names) do
    local id=g.get(object_type,name)
    if id then kinds[id]={name=name,label=label} end
  end
  return {
    world=assert(g.find('Lens.Gameplay.Modules.Azur','AzurWorld'),'world unavailable'),
    camera=assert(g.find('UnityEngine','Camera'),'camera unavailable'),
    spawner=assert(g.find('Azur.Gameplay.Table','TDWorldSpawnerTable'),'spawner table unavailable'),
    map_table=assert(g.find('Azur.Gameplay.Table','TDWorldmapTable'),'map table unavailable'),
    ui_manager=assert(g.find('Azur.Gameplay.UI','UIManager'),'UI manager unavailable'),
    mask_manager=assert(g.find('Lens.Gameplay.UI.BlackMask','BlackMaskManager'),'loading mask unavailable'),
    world_kind=g.get(g.find('Azur.Gameplay.World.Proxy','EWorldType'),'World'),
    stack=g.get(g.find('Azur.Gameplay','EUIGroup'),'Stack'),
    complete=g.get(complete_state,'Complete'),
    kinds=kinds,
    states={[g.get(complete_state,'UnComplete')]='未完成',[g.get(complete_state,'Complete')]='已完成'},
  }
end

local function display_context(g)
  local world=g.invoke(api.world,'get_Instance',{})
  local proxy=g.invoke(api.world,'get_proxyCenter',{})
  if not world or not proxy or not g.invoke(world,'get_inGame',{}) or
      not g.invoke(proxy,'get_worldStarted',{}) then return end
  if g.invoke(proxy,'get_curWorldType',{})~=api.world_kind then return nil,'当前场景已隐藏宝箱图标' end
  local service=g.invoke(api.world,'get_service',{})
  local map=service and g.get(service,'map')
  local mask=g.invoke(api.mask_manager,'get_Instance',{})
  if not map or not g.invoke(service,'get_inScene',{}) or not g.invoke(map,'get_IsScenePrepared',{}) or
      (mask and g.invoke(mask,'get_IsAnyShowing',{})) then return end
  local page=g.invoke(api.ui_manager,'GetShowedTopPage',{'Azur.Gameplay.EUIGroup'},api.stack)
  if not page or tostring(g.typeof(page))~='Lens.Gameplay.UI.PageMainCity' then
    return nil,'已打开其他界面，宝箱图标已隐藏'
  end
  local scene=g.invoke(world,'get_CurWorldId',{})
  if scene and scene>0 then return scene,nil,map end
end

local function add(g,by_id,id,kind,position,spawner,source)
  if not position then return end
  local x,y,z=xyz(g,position)
  if math.abs(x)<math.huge and math.abs(y)<math.huge and math.abs(z)<math.huge then
    by_id[id]={id=id,kind=kind,position=position,x=x,y=y,z=z,spawner=spawner or 0,source=source}
  end
end

local function map_records(g,by_id,map,scene,ids,kind,source)
  if not ids then return end
  for i=0,g.invoke(ids,'get_Count',{})-1 do
    local id=g.invoke(ids,'get_Item',int,i)
    if not by_id[id] then
      local data=g.invoke(map,'GetServerData',int,id)
      if data and g.get(data,'active') and not g.get(data,'complete') then
        local position,spawner
        local dynamic=g.invoke(map,'GetDynamicData',int,id)
        if dynamic and g.get(dynamic,'worldMapId')==id then
          position=g.get(dynamic,'pos')
          spawner=g.get(dynamic,'spawnerId')
        elseif source=='map_static' then
          local row=g.invoke(api.map_table,'GetData',map_id_sig,id,scene)
          if row and g.invoke(row,'get_id',{})==id then
            position=g.invoke(row,'get_Position',{})
            spawner=g.invoke(row,'get_spawnerId',{})
          end
        end
        if g.get(data,'hasBornPositionSet') then position=g.get(data,'bornPosition') end
        add(g,by_id,id,kind,position,spawner,source)
      end
    end
  end
end

local function scan_map(g,by_id,map,scene)
  for id,kind in pairs(api.kinds) do
    map_records(g,by_id,map,scene,g.invoke(map,'GetObjectsIdByType',kind_sig,id),kind,'map_static')
    map_records(g,by_id,map,scene,g.invoke(map,'GetObjectsIdByTypeFromRebornPos',kind_sig,id),kind,'map_dynamic')
  end
end

local function scan(ctx,g,map,scene)
  range=math.max(50,math.min(50000,math.floor(ctx.setting('range_m',5000))))
  local by_id={}
  local ok,err=pcall(scan_map,g,by_id,map,scene)
  if not ok and err~=last_map_error and ctx.setting('debug_log',false) then
    ctx.log('chest_scan map_scan_failed '..tostring(err))
  end
  last_map_error=not ok and err or nil
  local manager=g.invoke(api.world,'get_WorldMapMgr',{})
  local units=g.get(manager,'m_AllWorldMapUnits')
  local values=g.invoke(units,'get_Values',{})
  local iterator=g.invoke(values,'GetEnumerator',{})
  while g.invoke(iterator,'MoveNext',{}) do
    local unit=g.invoke(iterator,'get_Current',{})
    local read,kind=pcall(g.get,unit,'ObjectType')
    if read and api.kinds[kind] then
      local id=g.invoke(unit,'get_WorldMapId',{})
      if id>0 then
        if g.invoke(unit,'get_LogicActive',{}) and g.invoke(map,'GetObjectCompleteState',int,id)~=api.complete then
          add(g,by_id,id,api.kinds[kind],g.invoke(unit,'get_logicPosition',{}),g.invoke(unit,'get_SpawnerId',{}),'world_unit')
        else
          by_id[id]=nil
        end
      end
    end
  end
  local found={}
  for _,candidate in pairs(by_id) do found[#found+1]=candidate end
  table.sort(found,function(a,b) return a.id<b.id end)
  return found
end

local function nearest(g,camera,list,px,py,pz)
  local visible,close,visible_distance,close_distance
  for _,c in ipairs(list) do
    local d=(c.x-px)^2+(c.y-py)^2+(c.z-pz)^2
    if not close_distance or d<close_distance then close,close_distance=c,d end
    if camera and (not visible_distance or d<visible_distance) then
      local x,y,z=xyz(g,g.invoke(camera,'WorldToViewportPoint',vector3,c.position))
      if z>0 and x>=0 and x<=1 and y>=0 and y<=1 then visible,visible_distance=c,d end
    end
  end
  return visible or close,visible_distance or close_distance,visible~=nil
end

local function spawner_row(g,id)
  if id<=0 then return end
  local row=g.invoke(api.spawner,'GetData',int,id)
  if row and g.invoke(row,'get_id',{})==id then return row end
end

local function report(ctx,state,message)
  if state..message~=last_report then
    ctx.report(state,message)
    last_report=state..message
  end
end

local function log(ctx,key,detail)
  if not ctx.setting('debug_log',false) then
    last_log=nil
    return
  end
  if key~=last_log then
    ctx.log('chest_scan '..detail)
    last_log=key
  end
end

local function summarize(ctx,g,map,camera,px,py,pz,shown,native_icon)
  local candidate,distance,in_view=nearest(g,camera,targets,px,py,pz)
  if not candidate then
    report(ctx,'active','当前地图未读到可显示的宝箱')
    log(ctx,'empty:'..scene_id,('scene=%d displayed=0'):format(scene_id))
    return
  end
  local id=candidate.id
  local state=g.invoke(map,'GetObjectCompleteState',int,id)
  local row=spawner_row(g,candidate.spawner)
  local label=row and g.invoke(row,'get_name',{})
  local name=label and g.invoke(label,'ToString',{})
  if not name or name=='' then name=candidate.kind.label end
  local meters=math.sqrt(distance)
  report(ctx,'active',('已显示 %d 个宝箱 · %s %.1f 米 · %s · %s · 地图 %d · ID %d'):format(
    shown,in_view and '画面内' or '最近',meters,name,api.states[state] or '状态未知',scene_id,id))

  if ctx.setting('debug_log',false) then
    local key=('%d:%d:%d:%s:%d:%s'):format(scene_id,id,state,tostring(in_view),shown,tostring(native_icon))
    if key~=last_log then
      local reward=row and g.invoke(row,'get_openBoxReward',{}) or ''
      local interaction=row and g.invoke(row,'get_interactParams',{}) or ''
      local blueprint=row and g.invoke(row,'get_blueprint',{}) or 0
      log(ctx,key,('scene=%d displayed=%d native_icon=%s source=%s id=%d kind=%s name=%q distance_m=%.2f pos=(%.2f,%.2f,%.2f) in_view=%s state=%d spawner=%d blueprint=%d interact_params=%q open_box_reward=%q'):format(
        scene_id,shown,tostring(native_icon),candidate.source,id,candidate.kind.name,name,meters,candidate.x,candidate.y,candidate.z,
        tostring(in_view),state,candidate.spawner,blueprint,interaction,reward))
    end
  else
    last_log=nil
  end
end

local function frame(ctx,g)
  if not api then
    if not ctx.world_ready() then return end
    api=init(g)
  end
  local scene,hidden,map=display_context(g)
  if not scene then
    if hidden then hud.hide(g) else hud.clear(g) end
    scan_elapsed=scan_interval
    if not hidden then scene_id,targets=nil,{} end
    report(ctx,hidden and 'active' or 'loading',hidden or '等待游戏场景就绪')
    return
  end
  local rescan=scene_id~=scene or scan_elapsed>=scan_interval
  if rescan then
    if not ctx.world_ready() then
      hud.hide(g)
      report(ctx,'loading','等待角色就绪')
      return
    end
    if scene_id~=scene then hud.clear(g) end
    targets=scan(ctx,g,map,scene)
    scene_id,scan_elapsed=scene,0
  end
  local camera=g.invoke(api.camera,'get_main',{})
  local player=g.invoke(g.invoke(api.world,'get_playerMgr',{}),'get_myPlayerData',{})
  local position=player and g.invoke(player,'get_mainControlPosition',{})
  if not position then hud.hide(g); return end
  local px,py,pz=xyz(g,position)
  local shown,native_icon=hud.draw(g,camera,targets,px,py,pz,range)
  if rescan then summarize(ctx,g,map,camera,px,py,pz,shown,native_icon) end
end

function mod.on_start(ctx)
  api,scene_id,last_report,last_log,last_error,last_map_error=nil,nil,nil,nil,nil,nil
  elapsed,scan_elapsed,targets=0,scan_interval,{}
  report(ctx,'loading','等待游戏场景就绪')
end

function mod.on_tick(ctx,dt)
  elapsed=elapsed+math.min(dt,0.1)
  scan_elapsed=scan_elapsed+math.min(dt,scan_interval)
  if elapsed<draw_interval then return end
  elapsed=elapsed%draw_interval
  local g=ctx.game
  local ok,err=pcall(frame,ctx,g)
  if ok then last_error=nil; return end
  pcall(hud.hide,g)
  if last_error~=err then
    last_error=err
    report(ctx,'loading','宝箱提示暂不可用')
    log(ctx,'error:'..tostring(err),'read_failed '..tostring(err))
  end
end

function mod.on_stop(ctx)
  hud.clear(ctx.game)
  return true
end

return mod
