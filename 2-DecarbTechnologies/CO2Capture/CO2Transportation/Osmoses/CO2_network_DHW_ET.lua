--[[
Authors : Raluca Suciu et al, Towards energy-autonomous cities using CO2 networks and Power to Gas storage
References: Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle
Revisited by M.Kermani, Daniel Florez-Orrego 
--]]

local osmose  = require 'osmose'
local math    = require 'math'
local ET      = osmose.Model 'CO2_network_DHW'
--local TP = require 'osmose.helpers.thermoprop'
local TP      = require 'osmose.helpers.thermoprop' {model = ET, do_cache = true}.TP


ET.header = {
	name = '',
	displayName = '',
	authors = {'Raluca Suciu Daniel, EPFL IPESE research group'},
	developers = {''},
	contributors = {'Daniel Flórez-Orrego, EPFL IPESE research group'},
	creation_date = '',
	updates = {''},
	versions = {''},
	confidentiality = {''},
	title = 'CO2 network domestic hot water',
	description = [[CO2 network domestic hot water]],
	references = {''},
	adaptedwith = {},
	notes =  {}
  }

ET.inputs = {
  
  --------------------
  ---- PARAMETERS ----
  --------------------
  Thws          = {default = 55, unit = 'C'}, -- temperature water heating supply
  Thwr          = {default = 10, unit = 'C'}, -- temprature water heating return
  T_cond_out1   = {default = 289.15, unit = 'K'}, -- temperature condenser outlet 16°C
  P_cond_out1   = {default = 9000000, unit = 'Pa'}, -- pressure condenser oulet --9000000
  substance     = {default = {'CO2'}, unit = nil},
  comp          = {default = {1}, unit = nil},
  tool          = {default = 'coolprop', unit = nil},
  T_CO2_13      = {default = 13, unit = 'C'}, -- T liq CO2 C
  T_CO2_13_K    = {default = 286.15, unit = 'K'}, -- T liq CO2 K
  T_CO2_15      = {default = 15, unit = 'C'}, -- T vap CO2 C
  T_CO2_15_K    = {default = 288.15, unit = 'K'}, -- T vap CO2 K
  P_CO2_13      = {default = 5100000, unit = 'Pa'}, -- pressure liq CO2
  P_CO2_15      = {default = 5000000, unit = 'Pa'}, -- pressure vap CO2
  m_CO2         = {default = 1, unit = 'kg/s'}, -- mass of CO2
  dT_superheat  = {default = 1, unit = 'C'},                    -- hp characteristics, dt of CO2 superheating
  --heat_CO2      = {default = 186.4, unit = 'kW'}, -- CO2 latent heat for 1 kg/s 50 bar from 13°C-15°C

  --------------------
  ---- dTmin --------- 
  --------------------  
  dTmin_wc      = {default = 5, unit = 'C'}, -- dtmin waterloop/CO2 --5
  dTmin_hpdwh    = {default = 2.5, unit = 'C'}, -- dtmin contribution condenser side --2.5

  --------------------
  ---- ECONOMICS -----
  --------------------
  costinv1          = {default = 5680, unit = 'Euro'}, --  Cost: Henchoz, Samuel, et al.Energy 85 (2015): 221-235
  costinv2          = {default = 1240, unit = 'Euro/kW'}, -- per kWee
  i                 = {default = 0.06, unit = ''},
  n                 = {default = 40, unit = ''},
}

ET.outputs = {
  T_cond      = {job = "Thws + 273.15 + dTmin_wc" , unit = 'K'}, -- T inlet condenser 60°C
  T_evap      =  {job = "T_CO2_15 + 273.15", unit = 'K'}, -- T evaporator 14°C

  -- enthalpy of CO2:
  -- state 5: compressor inlet
  HP5         = {job = function() return TP('T',T_evap(),'P',P_CO2_15,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- state 6is: compressor outlet (isentropic)
  HP6is       = {job = function() return TP('P',P_cond_out1,'S',HP5().S,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- efficiencies [Wang et al. - Experimental investigation on air-source transcritical CO2 heat pump water heater system...]
  eta_c_mech  = {job = '0.64107 + 0.07487 * HP6is().P/HP5().P', unit = ''}, -- mechanical efficiency of the compressor 
  eta_c_is    = {job = '0.8014 - 0.04842', unit = ''}, -- isentropic efficiency of the compressor
  -- enthalpy at state 6: compressor outlet (actual)
  H6          = {job = 'HP5().H + (HP6is().H - HP5().H)/eta_c_is()', unit = 'J/kg'},
  -- state 6: condenser inlet (actual)
  HP6         = {job = function() return TP('H',H6(),'P',P_cond_out1,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- state 7: condenser outlet
  HP7         = {job = function() return TP('T',T_cond_out1,'P',HP6().P,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, -- "condensor" outlet (DHW part)
  -- state 8: expansion valve outlet
  HP8         = {job = function() return TP('H',HP7().H,'P',HP5().P,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --outlet of the valve (DHW part)
  -- Transcritical heat pump power consumption and other characteristics
  HP_E        = {job = "m_CO2*(HP6().H - HP5().H)/eta_c_mech()/1000", unit = 'kW'}, --compressor power
  HP_Qc       = {job = "m_CO2*(HP6().H - HP7().H)/1000", unit = 'kW'}, -- transcritical (condenser) cooler load, kW
  HP_Qe       = {job = "m_CO2*(HP5().H - HP8().H)/1000", unit = 'kW'}, -- evaporator load, kW
  T_cond_in   = {job = 'HP6().T-273.15', unit = 'C'}, -- transcritical (condenser) inlet temperature
  T_cond_out  = {job = 'HP7().T-273.15', unit = 'C'}, -- transcritical (condenser) outlet temperature
  --T_evap_lm   = {job = "T_evap()-273.15" , unit = 'C'}, -- T evaporator in °C is assumed as constant
  -- for theoretical COP, calculate the logarithmic mean of inlet and outlet temperatures in the condenser. It could be also calculated as T = delta S/delta H   
  --T_cond_lm   = {job = function() return (T_cond_in()-T_cond_out())/math.log((T_cond_in()+273.15)/(T_cond_out()+273.15)) - 273.15 end, unit = 'C'},
  HP_COP      = {job = "HP_Qc()/HP_E()", unit = ''}, -- transcritical HP COP
  --HP_COPth    = {job = "(T_cond_lm()+273.15)/(T_cond_lm()-T_evap_lm())" , unit = ''},   -- HP theoretical COP
  --eta_HP      = {job = "HP_COP()/HP_COPth()" , unit = ''},   -- second law HP efficiency
-- Investment costs 
  Cinv1       = {job = 'costinv1*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2       = {job = 'costinv2*(i*((1+i)^n)/((1+i)^n-1))*HP_E()', unit = 'Euro/yr'},
}

ET:addLayers {Elec = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {CO2_liq = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {CO2_vap = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {DistriCost = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {heatDHW = {type ='HeatCascade', unit ='kW'}}

ET:addUnit("HP_dhw", {type = 'Utility',Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1', Cinv2 = 'Cinv2'})
ET["HP_dhw"]:addStreams {
  CO2_dhw_in = rs({'CO2_vap', 'in', 'm_CO2'}), 
  CO2_dhw_out = rs({'CO2_liq', 'out', 'm_CO2'}),
  Elec_dhw = rs({'Elec', 'in', 'HP_E'}),
  Heat_dhw = qt({tin = 'T_cond_in', hin = 'HP_Qc', tout = 'T_cond_out', hout = 0, dtmin = 'dTmin_hpdwh', HC='heatDHW'}), 
  --heat_distribution = rs({'DistriCost', 'out', 'HP_Qe'}),
}

return ET

