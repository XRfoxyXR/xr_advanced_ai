XR_AI.Config = {}
XR_AI.Config.Combat=CreateConVar("xr_ai_combat","1",FCVAR_ARCHIVE,"Experimental game combat decisions",0,1)
XR_AI.Config.RandomSpecialization=CreateConVar("xr_ai_random_specialization","1",FCVAR_ARCHIVE)
XR_AI.Config.ContactReports = CreateConVar("xr_ai_contact_reports", "1", FCVAR_ARCHIVE)
XR_AI.Config.Tactical = CreateConVar("xr_ai_tactical", "1", FCVAR_ARCHIVE)
XR_AI.Config.Enabled = CreateConVar("xr_ai_enabled", "1", FCVAR_ARCHIVE)
XR_AI.Config.Debug = CreateConVar("xr_ai_debug", "1", FCVAR_ARCHIVE)
XR_AI.Config.Interval = 0.25
XR_AI.Config.MemoryDuration = 15
XR_AI.Config.SightRange = 1800
XR_AI.Config.FOV = 110
XR_AI.Config.HearingDuration = 8
XR_AI.Config.ScanBudget = 4
XR_AI.Config.Log = CreateConVar("xr_ai_log", "1", FCVAR_ARCHIVE)

XR_AI.Config.Control = CreateConVar("xr_ai_control", "1", FCVAR_ARCHIVE)
XR_AI.Config.ActionCooldown = 4

XR_AI.Config.ContactGrace = 1.8
XR_AI.Config.DecisionHold = 1.5
XR_AI.Config.SwitchMargin = 12
XR_AI.Config.ArrivalRadius = 96
XR_AI.Config.ActionTimeout = 12

XR_AI.Config.Groups = CreateConVar("xr_ai_groups", "1", FCVAR_ARCHIVE)
XR_AI.Config.GroupRadius = 700

XR_AI.Config.Social = CreateConVar("xr_ai_social", "1", FCVAR_ARCHIVE)

XR_AI.Config.SquadTasks = CreateConVar("xr_ai_squad_tasks", "1", FCVAR_ARCHIVE)

XR_AI.Config.Agent=CreateConVar("xr_ai_agent", "1", FCVAR_ARCHIVE)
XR_AI.Config.Exploration=CreateConVar("xr_ai_exploration", "1", FCVAR_ARCHIVE)
XR_AI.Config.AgentLearning=CreateConVar("xr_ai_agent_learning", "1", FCVAR_ARCHIVE)

XR_AI.Config.MoveLayout=CreateConVar("xr_ai_move_layout","2",FCVAR_ARCHIVE,"Sandbox MOVE layout: 0 legacy, 1 line, 2 grid",0,2)

XR_AI.Config.PersistentTasks=CreateConVar("xr_ai_persistent_tasks","1",FCVAR_ARCHIVE,"Persistent autonomous game movement assignments",0,1)

XR_AI.Config.FactionKnowledge=CreateConVar("xr_ai_faction_knowledge","1",FCVAR_ARCHIVE,"Faction sandbox knowledge and exploration sharing",0,1)
