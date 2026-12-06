XR_AI.BuilderClasses={
 {id='combine_soldier',name='Солдат Альянса',class='npc_combine_s',model='models/combine_soldier.mdl',faction='combine'},
 {id='combine_elite',name='Элита Альянса',class='npc_combine_s',model='models/combine_super_soldier.mdl',faction='combine'},
 {id='combine_prison_guard',name='Тюремная охрана',class='npc_combine_s',model='models/combine_soldier_prisonguard.mdl',faction='combine'},
 {id='metropolice',name='Метрокоп',class='npc_metropolice',faction='police'},
 {id='rebel',name='Повстанец',class='npc_citizen',faction='rebel'},
 {id='rebel_medic',name='Штатный медик',class='npc_citizen',faction='rebel'}
}
XR_AI.BuilderByID={}
for _,c in ipairs(XR_AI.BuilderClasses) do XR_AI.BuilderByID[c.id]=c end
XR_AI.BuilderWeapons={{id='weapon_smg1',name='SMG'},{id='weapon_ar2',name='AR2'},{id='weapon_shotgun',name='Дробовик'},{id='weapon_pistol',name='Пистолет'},{id='weapon_stunstick',name='Дубинка'}}
XR_AI.BuilderTraits={'aggression','courage','discipline','survival','curiosity'}
