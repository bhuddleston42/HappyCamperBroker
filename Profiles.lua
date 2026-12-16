local _, ns = ...
local times={}
for i=0,60 do times[#times+1]=i*60 end
ns.RegisterProfiles({
    title="Happy Camper Broker", note="Warning time and quiet mode transfer. Snoozes and the original window settings stay local.",
    defaults={warningSeconds=300,quietUI=true}, rules={warningSeconds={0,3600}}, account=true,
    ready=function() return ns.brokerReady end,
    read=function() return HappyCamperLDBDB end,
    write=function(v, old)
        HappyCamperLDBDB.warningSeconds=v.warningSeconds
        if old.quietUI~=v.quietUI then SlashCmdList.HAPPYCAMPERLDB(v.quietUI and "quiet" or "restore") end
        ns.RefreshBroker()
    end,
    panel={{"quietUI","Quiet mode"},{"warningSeconds","Warn before expiry",times,function(s) return (s/60).." min" end}},
})
