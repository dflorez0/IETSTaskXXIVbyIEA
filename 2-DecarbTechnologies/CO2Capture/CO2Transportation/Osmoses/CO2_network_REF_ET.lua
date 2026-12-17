--[[
Authors : Raluca Suciu et al, Towards energy-autonomous cities using CO2 networks and Power to Gas storage
References: Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle
Revisited by M.Kermani, Daniel Florez-Orrego 
--]]

local osmose  = require 'osmose'
local math    = require 'math'
local ET      = osmose.Model 'CO2_network_REF'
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
	title = 'CO2 network refrigeration',
	description = [[CO2 network refrigeration]],
	references = {''},
	adaptedwith = {},
	notes =  {}
  }


ET.inputs = {
  --------------------
  ---- PARAMETERS ----
  -------------------- 
  Trs               = {default = 1, unit = 'C'}, -- temperature refrigeration service supply
  Trr               = {default = 6, unit = 'C'}, -- -- temperature refrigeration service return
  substance        = {default = {'CO2'}, unit = nil},
  m_CO2             = {default = 1, unit = 'kg/s'}, -- mass of CO2
  comp              = {default = {1}, unit = nil},
  tool              = {default = 'coolprop', unit = nil},

  T_CO2_13      = {default = 13, unit = 'C'}, -- T liq CO2 C
  T_CO2_13_K    = {default = 286.15, unit = 'K'}, -- T liq CO2 K
  T_CO2_15      = {default = 15, unit = 'C'}, -- T vap CO2 C
  T_CO2_15_K    = {default = 288.15, unit = 'K'}, -- T vap CO2 K
  P_CO2_13      = {default = 5100000, unit = 'Pa'}, -- pressure liq CO2
  P_CO2_15      = {default = 5000000, unit = 'Pa'}, -- pressure vap CO2
  --heat_CO2      = {default = 186.4, unit = 'kW'}, -- CO2 latent heat for 1 kg/s 50 bar from 13°C-15°C
  
  --------------------
  ---- dTmin --------- 
  --------------------  
  dTmin_rr      = {default = 5, unit = 'C'}, 
  dTmin_ref     = {default = 2.5, unit = 'C'}, -- dtmin refrigerant contribution
  dT_superheat  = {default = 2, unit = 'C'}, -- RF characteristics, CO2 superheating
  dT_subcool    = {default = 1, unit = 'C'}, -- RF characteristics dt of CO2 subcooling
  dTmin_rc      = {default = 1.4, unit = 'C'},                                               -- dtmin refrigerant/CO2
  --------------------
  ---- ECONOMICS -----
  --------------------
  costinv1          = {default = 5680, unit = 'Euro'}, -- assume same cost than refrigerator
  costinv2          = {default = 1240, unit = 'Euro/kW'},
  i                 = {default = 0.08, unit = nil},
  n                 = {default = 40, unit = nil},
}

ET.outputs = {
  T_evap      = {job = "Trs + 273.15 - dTmin_rr" , unit = 'K'}, -- -4°C
  T_cond      = {job = "T_CO2_13 + 273.15 + dT_subcool", unit = 'K'}, --14°C
  T_cond_sc   = {job = "T_cond() - dT_subcool", unit = 'K'},
  T_evap_sh   = {job = "T_evap() + dT_superheat", unit = 'K'},
  -- state 1: saturated liquid at the condenser outlet
  RF1         = {job = function() return TP('T',T_cond(),'Q',0,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- state 1sc: subcooled liquid at the condenser outlet
  RF1sc       = {job = function() return TP('T',T_cond_sc(), 'P', RF1().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --condensation end (subcooled)
  -- state 3: saturated vapor at the evaporator pressure
  RF3         = {job = function() return TP('T',T_evap(),'Q',1,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --evaporator outlet (saturated vapour)
  -- state 3sh: superheated vapor at the evaporator pressure
  RF3sh       = {job = function() return TP('T', T_evap_sh(), 'P', RF3().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --evaporator outlet (superheated)
  -- state 2: expansion valve outlet
  RF2         = {job = function() return TP('P',RF3sh().P,'H',RF1sc().H,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --(isenthalpic) expansion valve outlet
  -- efficiencies [Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle]
  eta_c_mech  = {job = "0.85", unit = nil}, -- mechanical efficiency of the compressor
  eta_c_is    = {job = "0.874 - 0.0134 * RF1().P/RF3().P", unit = nil}, -- isentropic efficiency of the compressor
  -- state 4is: compressor outlet (isentropic) 
  RF4is       = {job = function() return TP('P',RF1().P,'S',RF3sh().S,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --compressor outlet (isentropic properties)
  -- enthalpy at state 4: compressor outlet (actual)
  H4          = {job = "RF3sh().H + (RF4is().H - RF3sh().H)/eta_c_is()", unit = 'J/kg'}, --enthalpy at the outlet of the compressor hotter than 15°C...
  -- state 4: compressor outlet (actual)
  RF4         = {job = function() return TP('P',RF1sc().P,'H',H4(),substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --condensor inlet
  -- states of CO2 streams inlet 15°C and outlet 13°C
  CO2_13      = {job = function() return TP('T',T_CO2_13_K,'P',P_CO2_13,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, -- 
  CO2_15      = {job = function() return TP('T',T_CO2_15_K,'P',P_CO2_15,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --
  -- Enthalpy change of CO2 from state 15°C to state 13°C, corresponding to the evaporator heat
  RF_Qc       = {job = "(CO2_15().H-CO2_13().H)*m_CO2/1000", unit = 'kW'}, -- heat of evaporation of CO2, 1kg/s, in kW
  m_CO2actual = {job = "RF_Qc()*1000/(RF4().H - RF1sc().H)", unit = 'kg/s'}, --kg/s, correcting the mass flow for including the sensible heat (lower mass flow at higher temperature)
  RF_E        = {job = "m_CO2actual()*(RF4().H - RF3sh().H)/eta_c_mech()/1000", unit = 'kW'}, --compressor power
  RF_Qe       = {job = "m_CO2actual()*(RF3sh().H - RF2().H)/1000", unit = 'kW'}, --evaporator heat load
  T_evap_in   = {job = 'RF2().T - 273.15', unit = 'C'}, --T evaporator inlet 
  T_evap_out  = {job = 'RF3sh().T - 273.15', unit = 'C'}, --T evaporator outlet
  -- for theoretical COP, calculate the logarithmic mean of inlet and outlet temperatures in the evaporator. It could be also calculated as T = delta S/delta H
  --T_cond_lm   = {job = "T_cond()-273.15" , unit = 'C'}, -- T condenser in °C is assumed as constant
  --T_evap_lm   = {job = function() if T_evap_in() == T_evap_out() then return T_evap_in() else return (T_evap_out()-T_evap_in())/math.log((T_evap_out()+273.15)/(T_evap_in()+273.15)) - 273.15 end end, unit = 'C'},
  RF_COP      = {job = "RF_Qe()/RF_E()", unit = 'nil'}, -- Refrigerator COP
  --RF_COPth    = {job = "(T_evap_lm()+273.15)/(T_cond_lm()-T_evap_lm())" , unit = nil}, -- Refrigerator theoretical COP
  --eta_RF      = {job = "RF_COP()/RF_COPth()" , unit = nil},   -- second law RF efficiency
  -- Investment costs 
  Cinv1       = {job = 'costinv1*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2       = {job = 'costinv2*RF_E()*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
}

ET:addLayers {Elec = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {CO2_liq = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {CO2_vap = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {DistriCost = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {heatRF = {type ='HeatCascade', unit ='kW'}}

ET:addUnit("RF_ref", {type = 'Utility',Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1', Cinv2 = 'Cinv2'})
ET["RF_ref"]:addStreams {
  CO2_ref_in = rs({'CO2_liq', 'in', 'm_CO2actual'}), -- kg/s
  CO2_ref_out = rs({'CO2_vap', 'out', 'm_CO2actual'}), -- kg/s
  Elec_ref = rs({'Elec', 'in', 'RF_E'}), -- kW
  Heat_ref = qt({tin = 'T_evap_in', hin = 0, tout = 'T_evap_out', hout = 'RF_Qe', dtmin = 'dTmin_ref', HC='heatRF'}), --alpha =  1, HC = 'heatCO2net'
  --heat_distribution = rs({'DistriCost', 'out', 'RF_Qc'}),
}

return ET

