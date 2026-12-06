-- Specialization is independent of faction, native class and future command role.
XR_AI.Specializations = {
    {id="generalist",name="Универсальный боец"},
    {id="assault",name="Штурмовик"},
    {id="medic",name="Медик"},
    {id="scout",name="Разведчик"},
    {id="support",name="Поддержка"},
    {id="heavy",name="Тяжёлый боец"},
    {id="engineer",name="Инженер"},
    {id="sniper",name="Снайпер"}
}
XR_AI.SpecializationByID={}
for _,v in ipairs(XR_AI.Specializations) do XR_AI.SpecializationByID[v.id]=v end
