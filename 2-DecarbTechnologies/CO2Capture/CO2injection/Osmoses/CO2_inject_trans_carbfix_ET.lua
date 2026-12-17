local osmose            = require 'osmose'
local et                = osmose.Model 'CO2_inject_carbfix'
local cost_defaults     = require 'equipmentcost.cost_defaults'
local Compressor        = require 'equipmentcost.compressors.cost_compressor_centrifugal'
local math              = require 'math'
--local layers            = require 'ET.TRILATE_workshop.Layers_ET'
--setmetatable(et.layers,layers.layers_metatable)

et.header = {
  name = '',
  displayName = '',
  authors = {'Daniel Flórez-Orrego, EPFL IPESE research group'},
  developers = {''},
  contributors = {'Dareen Dardor, EPFL IPESE'},
  creation_date = '',
  updates = {''},
  versions = {''},
  confidentiality = {''},
  title = 'CO2 transportation and injection unit',
  description = [[CO2 transportation and injection into basaltic rock formations for in-situ mineralization (CarbFix)]],
  references = {''},
  adaptedwith = {},
  notes =  {}
}

et.inputs = {

---------------------
----- Compressor ----
---------------------
  massflow            = {default = 1, unit = 'kg/h'},-- 1 kg/h of CO2 REFERENCE case for the model
  P_in                = {default = 1, unit = 'bar'}, -- low pressure CO2
  P_out               = {default = 150, unit = 'bar'}, -- compression up to transportation pressure
  P_drop              = {default = 0.6, unit = 'bar/km'}, -- pressure drop in typical CO2 transport pipe Ref: Design of CO2 transmission systems (https://www.projectconsulting.com/pcs-insights/design-of-co2-transmission-pipeline-systems-part-1#:~:text=A%20typical%20pipeline%20operates%20at)
  distance            = {default = 150, unit = 'km'}, -- distance from capture to injection sites based on Carbfix basaltic rock formation locations (Where it works? Carbfix Mineral storage Atlas: https://orkuveitan.maps.arcgis.com/apps/View/index.html?appid=ab4d5798f716486c9b9041277e97cf1d)
  P_in_recomp         = {default = 85, unit = 'bar'}, -- pressure at recompression stage after 100 km to avoid going below 75 bar transport pressure heuristic
  P_out_recomp        = {default = 125, unit = 'bar'}, -- compression up to transport pressure
  Spec_power_recomp   = {default = 0.0049, unit = 'kWh/kgCO2'}, -- recompression power from 85 to 125 bar estimated using Aspen
  Spec_power_water    = {default = 0.075, unit = 'kWh/kgCO2'}, -- water pumping power to 25 bar from carbfix process specification 75kWh/tCO2 average
  T_in                = {default = 300, unit = 'K'},
  eff_comp            = {default = 0.75, unit = '-'},
  R_CO2               = {default = 188.95, unit = 'J/(kgK)'},
  k_CO2               = {default = 1.289, unit = '-'}, -- https://www.ohio.edu/mechanical/thermo/property_tables/gas/idealGas.html
  material_comp       = {default = 'CS', unit = nil},
  dtmin_intercool     = {default = 5, unit = 'C'},
  Mass_min_comp       = {default = 4303, unit = 'kg/h'}, -- minimum compressor size 450 kW
  Mass_max_comp       = {default = 28686, unit = 'kg/h'}, -- maximum compressor size 3000 kW
  maintenance         = {default = 5/100, unit = '-'}, -- 5% of capex

---------------------
----- Economics ----
---------------------
  i                 = {default = 0.06, unit = nil},
  n                 = {default = 25, unit = nil},
  Spec_cost_transport = {default = 0.01, unit = 'Euro_2017/kg CO2'}, -- 10 €/tCO2 average CO2 pipeline transportation cost multiple references check! OK! Ref report: TOWARDS IMPROVED GUIDELINES FOR COST EVALUATION OF CARBON CAPTURE AND STORAGE 
  CEPCI_2020  = {default = 596.2,    unit = '-', description = 'actual CEPCI'},
  CEPCI_2017  = {default = 567.5,    unit = '-', description = '2017 CEPCI'},
}
 
et.outputs = {
---------------------
-- Compressor --
---------------------
  spec_work_kwh         = {job= function() return (1/eff_comp)*R_CO2*T_in*math.log(P_out/P_in)/1000/3600 end, unit='kWh/kg'}, -- electric power per kg of CO2 (0.1 kWh/kg)
  spec_cool_kwh         = {job= '0.2', unit='kWh/kg'}, -- intercooler heat rejection per kg of CO2 for 1->150 bar
  Fmin_comp             = {job='spec_work_kwh()*Mass_min_comp', unit='kW'},
  Fmax_comp             = {job='spec_work_kwh()*Mass_max_comp', unit='kW'},
  costMin_comp          = {job = function() return Compressor(cost_defaults(options.equipmentcost),spec_work_kwh()*Mass_min_comp, material_comp) end, unit = 'Euro'}, -- for minimum compressor 
  costMax_comp          = {job = function() return Compressor(cost_defaults(options.equipmentcost),spec_work_kwh()*Mass_max_comp, material_comp) end, unit = 'Euro'}, -- for maximum compressor 
  costinv2_comp         = {job = '(costMax_comp().BM-costMin_comp().BM)/(Fmax_comp()-Fmin_comp())', unit = 'Euro/kW'},  
  costinv1_comp         = {job = 'costMin_comp().BM-Fmin_comp()*costinv2_comp()', unit = 'Euro'}, -- Cinv1 = Co and Cmin = Cinv2 * Fmin + Co where Co is the intercept at F = O
  Cinv1_comp            = {job = function() return costinv1_comp()*(i*((1+i)^n)/((1+i)^n-1)) end, unit = 'Eur/yr'},
  Cinv2_comp            = {job = function() return costinv2_comp()*spec_work_kwh()*(i*((1+i)^n)/((1+i)^n-1)) end, unit = 'Eur/(kg/h)/yr'}, -- per kg/h of CO2, the size of the unit: Eur/kW times the kW per kg/h
  Annuity               = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-'},
  Cinv2_trans           = {job = 'Spec_cost_transport*massflow*8760*(CEPCI_2020/CEPCI_2017)', unit = 'Eur/y'},
  Cinv2_carbfix        = {job = 'Cinv2_comp() + Cinv2_trans()', unit = 'Eur/y'},
  Spec_work_carbfix     = {job = 'spec_work_kwh()+Spec_power_water+Spec_power_recomp', unit = 'Eur/y'},
  --Cop2_comp             = {job = 'maintenance*Cinv2_comp()/8760', unit = 'Eur/kg/h'}
}

et:addLayers {CO2          = {type ='ResourceBalance', unit ='kg/h'}}
et:addLayers {Elec         = {type ='ResourceBalance', unit ='kW'}}
et:addLayers {CO2inject     = {type ='ResourceBalance', unit ='kg/h'}}
et:addLayers {CO2CreditLayer = {type= 'ResourceBalance', unit = 'kg/h'}}
et:addLayers {CO2Fossil = {type= 'ResourceBalance', unit = 'kg/h'}}





et:addUnit('Compression_CO2', {type = 'Utility', Fmin = 0, Fmax = 10000000, Cost1 = 0, Cost2 =0, Cinv1 = 'Cinv1_comp', Cinv2 = 'Cinv2_carbfix'}) -- 82500
--et:addUnit('Compression_CO2', {type = 'Process', Mult=1, Cost1 = 0, Cost2 =0, Cinv1 = 'Cinv1_comp', Cinv2 = 'Cinv2_comp'}) -- 82500

et['Compression_CO2']:addStreams({
  --Intercool = qt({tin = 90 , hin = 'spec_cool_kwh', tout = 40, hout = 0, dtmin = 'dtmin_intercool', alpha = 1}), 
  Elec_in_total   = rs({'Elec', 'in', 'Spec_work_carbfix'}), -- electricity for CO2 compression and for pumping water in carbfix process
  CO2_gas_in = rs({'CO2', 'in', 'massflow'}),
  CO2_comp_out  = rs({'CO2inject', 'out', 'massflow'}), -- CO2 to methanator or to injection unit in resources giving credit for sequestration
})



--[[
-- === Dummy units
et:addUnit('Dummynjectout', {type = 'Process', Fmin = 1, Fmax = 1, Cost1 = 0, Cost2 =0, Cinv1 = 0, Cinv2 = 0})
et['Dummynjectout']:addStreams({
  Dummy_out1   = rs({'Dummy1', 'out', 'Cinv1_comp'}),
  Dummy_out2 = rs({'Dummy2', 'out', 'Cinv2_comp'})
})


et:addUnit('Dummynjectin', {type = 'Process', Fmin = 1, Fmax = 1, Cost1 = 0, Cost2 =0, Cinv1 = 0, Cinv2 = 0})
et['Dummynjectin']:addStreams({
  Dummy_in1   = rs({'Dummy1', 'in', 'Cinv1_comp'}),
  Dummy_in2 = rs({'Dummy2', 'in', 'Cinv2_comp'})
})
]]

return et

