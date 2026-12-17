local osmose            = require 'osmose'
local et                = osmose.Model 'CO2_inject_Aspen'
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
  contributors = {''},
  creation_date = '',
  updates = {''},
  versions = {''},
  confidentiality = {''},
  title = 'CO2 injection unit using Aspen Model',
  description = [[CO2 injection unit using Aspen Model]],
  references = {''},
  adaptedwith = {},
  notes =  {}
}

-- ASPEN users only
-- If the ET is based on Aspen Plus software, the following path needs to be defined:
et.software = {'Aspen', './ET/TRILATE_workshop/AspenFiles/GasesCompInterc.bkp'}
et.unitset = 'US-1' -- It can be US-1, SI, etc. -- defining the unit sets, if necessary, in Aspen

et.inputs = {

-- ASPEN users only
-- Inputting the value of the pressure outlet for injection
--P_in = {default = 1, unit = 'bar'},
P_in = {value = '1', unit = 'bar', path = "/Data/Streams/CO2IN/Input/PRES/MIXED"}, --  inlet pressure of first compressor stage
--P_out = {default = 150, unit = 'bar'},
P_out = {value = '200', unit = 'bar', path = "/Data/Blocks/CO2COMPR/Input/PRES"}, -- exit pressure of last compressor stage
--P_out_pump = {default = '250', unit = 'bar'}, 
P_out_pump = {value = '250', unit = 'bar', path = "/Data/Blocks/CO2PUMP/Input/PRES"}, -- exit pressure of supercritical pump
--massflow = {default = 1, unit = 'kg/h'},
massflow = {value = '1', unit = 'kg/h', path = "/Data/Streams/CO2IN/Input/TOTFLOW/MIXED"}, 
--T_in = {default = 40, unit = 'C'},
T_in = {value = '40', unit = 'C', path = "/Data/Streams/CO2IN/Input/TEMP/MIXED"}, -- Tin (same as the outlet intercooling temperature)
--eff_comp = {default = 0.8, unit = ''}, 
eff_comp = {value = '0.8', unit = '', path = "/Data/Blocks/CO2COMPR/Input/SEFF/1"}, -- e.g. setting the efficiency of the first stage of compression

---------------------
----- Compressor ----
---------------------
  material_comp       = {default = 'SS', unit = nil},
  dtmin_intercool     = {default = 5, unit = 'C'},
  Mass_min_comp       = {default = 10000, unit = 'kg/h'}, -- minimum compressor size for cost linearization
  Mass_max_comp       = {default = 20000, unit = 'kg/h'}, -- maximum compressor size for cost linearization
  maintenance         = {default = 5/100, unit = '-'}, -- 5% of capex

---------------------
----- Economics ----
---------------------
  i              = {default = 0.06, unit = nil},
  n              = {default = 25, unit = 'years'},
}
 
et.outputs = {

---------------------
-- Compressor --
---------------------
  electricPowerCP       = {path="/Data/Blocks/CO2COMPR/Output/WNET", unit='kW'},-- power consumption calculated by Aspen
  electricPowerPP       = {path="/Data/Blocks/CO2PUMP/Output/ELEC_POWER", unit='kW'},-- power consumption calculated by Aspen
  electricPower         = {job ='electricPowerCP()+electricPowerPP()', unit ='kW'}, -- overall power consumption
  IntercoolingDuty      = {path="/Data/Blocks/CO2COMPR/Output/QNET", unit='kW'}, -- Intercooling duty calculated by Aspen in kW (-out, +in)
  spec_work_kwh         = {job='electricPower()/massflow', unit='kWhee/kg'}, -- electric power per kg of CO2
  spec_cool_kwh         = {job='IntercoolingDuty()/massflow', unit='kWhth/kg'}, -- intercooler heat rejection per kg of CO2
  Fmin_comp             = {job='spec_work_kwh()*Mass_min_comp', unit='kW'},
  Fmax_comp             = {job='spec_work_kwh()*Mass_max_comp', unit='kW'},
  costMin_comp          = {job = function() return Compressor(cost_defaults(options.equipmentcost),spec_work_kwh()*Mass_min_comp, material_comp) end, unit = 'Euro'}, -- for minimum vessel volume
  costMax_comp          = {job = function() return Compressor(cost_defaults(options.equipmentcost),spec_work_kwh()*Mass_max_comp, material_comp) end, unit = 'Euro'}, -- for maximum vessel volume
  costinv2_comp         = {job = '(costMax_comp().BM-costMin_comp().BM)/(Fmax_comp()-Fmin_comp())', unit = 'Euro/kW'},  
  costinv1_comp         = {job = 'costMin_comp().BM-Fmin_comp()*costinv2_comp()', unit = 'Euro'}, -- Cinv1 = Co and Cmin = Cinv2 * Fmin + Co where Co is the intercept at F = O
  Cinv1_comp            = {job = function() return costinv1_comp()*(i*((1+i)^n)/((1+i)^n-1)) end, unit = 'Eur/yr'},
  Cinv2_comp            = {job = function() return costinv2_comp()*spec_work_kwh()*(i*((1+i)^n)/((1+i)^n-1)) end, unit = 'Eur/(kg/h)/yr'}, -- per kg/h of CO2, the size of the unit: Eur/kW times the kW per kg/h
  Cop2_comp             = {job = 'maintenance*Cinv2_comp()/8760', unit = 'Eur/kg/h'},
  Tout_CompStage        = {path="/Data/Blocks/CO2COMPR/Output/B_TEMP/3", unit='C'}, -- temperature of hot discharge at 3rd stage (used as representative)
  CoolerDuty            = {path="/Data/Blocks/COOLER/Output/QNET", unit='kW'}, -- cooling duty in the supercritical 'condenser'
  Tout_Cooler           = {path="/Data/Blocks/COOLER/Output/B_TEMP", unit='C'}, -- temperature of cooler outlet
}

et:addLayers {CO2       = {type ='ResourceBalance', unit ='kg/h'}}
et:addLayers {Elec      = {type ='ResourceBalance', unit ='kW'}}
et:addLayers {CO2inject = {type ='ResourceBalance', unit ='kg/h'}}


et:addUnit('Compression_CO2Aspen', {type = 'Utility', Fmin = 0.01, Fmax = 1000000000, Cost1 = 0, Cost2 ='Cop2_comp', Cinv1 = 'Cinv1_comp', Cinv2 = 'Cinv2_comp'}) -- 82500
et['Compression_CO2Aspen']:addStreams({
  --Intercool = qt({tin = 'Tout_CompStage' , hin = 0, tout = "T_in", hout = 'IntercoolingDuty', dtmin = 'dtmin_intercool', alpha = 1}), -- Observe hout, since in Aspen it is already negative!!!
  --Cooler    = qt({tin = 'T_in' , hin = 0, tout = "Tout_Cooler", hout = 'CoolerDuty', dtmin = 'dtmin_intercool', alpha = 1}), -- Observe hout, since in Aspen it is already negative!!!
  Elec_in   = rs({'Elec', 'in', 'electricPower'}),
  CO2_gas_in = rs({'CO2', 'in', 'massflow'}),
  CO2_comp_out  = rs({'CO2inject', 'out', 'massflow'}) -- CO2 to methanator
})




return et

