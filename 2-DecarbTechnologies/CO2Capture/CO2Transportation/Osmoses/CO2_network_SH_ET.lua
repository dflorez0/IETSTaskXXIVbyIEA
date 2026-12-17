--[[
Authors : Raluca Suciu et al, Towards energy-autonomous cities using CO2 networks and Power to Gas storage, In Proceedings of ECOS 2016, Portoroz, Slovenia, June 19-23, 2016.
References: Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle
Revisited by M.Kermani, Daniel Florez-Orrego 
--]]

local osmose  = require 'osmose'
local math    = require 'math'
local ET      = osmose.Model 'CO2_network_SH'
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
	title = 'CO2 network space heating',
	description = [[CO2 network space heating]],
	references = {''},
	adaptedwith = {},
	notes =  {}
  }

ET.inputs = {
  Ths               = {default = 56, unit = 'C'}, -- hot temperature space heating, old was 35
  substance         = {default = {'R1234yf'}, unit = nil},
  substance1        = {default = {'CO2'}, unit = nil},
  tool              = {default = 'coolprop', unit = nil},
  comp              = {default = {1}, unit = nil},
  T_CO2_13      = {default = 13, unit = 'C'},                   -- temperature liq CO2
  T_CO2_13_K    = {default = 286.15, unit = 'K'},               -- temperature liq CO2
  T_CO2_15      = {default = 15, unit = 'C'},                   -- temperature vap CO2
  T_CO2_15_K    = {default = 288.15, unit = 'K'},               -- temperature vap CO2
  P_CO2_13      = {default = 5100000, unit = 'Pa'},             -- pressure liq CO2
  P_CO2_15      = {default = 5000000, unit = 'Pa'},             -- pressure vap CO2
  m_CO2         = {default = 1, unit = 'kg/s'},                 -- CO2 massflow
  massflow      = {default = 1, unit = 'kg/s'},                -- scaled to m_CO2 = 1kg/s
  dTmin_rc      = {default = 2, unit = 'C'},                  -- dtmin refrigerant/CO2
  dTmin_wr      = {default = 4, unit = 'C'},                    -- dtmin waterloop/refrigerant
  dTmin_hpsh    = {default = 2, unit = 'C'},                    -- dtmin contribution evaporator side
  dT_superheat  = {default = 2, unit = 'C'},                    -- hp characteristics, dt of CO2 superheating
  dT_subcool    = {default = 1, unit = 'C'},                    -- hp characteristics. dt of CO2 subcooling
  --heat_CO2      = {default = 186.4, unit = 'kW'},             -- CO2 latent heat scaled to m_CO2

  --------------------
  ---ECONOMICS ------- 
  --------------------
  --The cost of a heat pump is 200-400 EUR/kWth, as per Arpagaus et al.
  costinv1          = {default = 5680, unit = 'Euro'}, --  Cost: Henchoz, Samuel, et al.Energy 85 (2015): 221-235
  costinv2          = {default = 1240, unit = 'Euro/kW'}, -- per kWee
  i                 = {default = 0.06, unit = nil},
  n                 = {default = 40, unit = nil},

}

ET.outputs = {
  T_cond      = {job = "Ths + 273.15 + dTmin_wr", unit = 'K'}, -- Tcond hotter than space heating
  T_evap      = {job = "T_CO2_13 + 273.15 - dTmin_rc", unit = 'K'}, -- T evap colder than CO2 at 13
  T_cond_sc   = {job = "T_cond() - dT_subcool", unit = 'K'}, -- Tcond - subcooling
  T_evap_sh   = {job = "T_evap() + dT_superheat", unit = 'K'}, -- Tevap + superheating
  -- Enthalpy of R1234yf: 
  --state 1: saturated liquid at the condenser outlet 
  HP1         = {job = function() return TP('T',T_cond(),'Q',0,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  --state 1sc: subcooled liquid at the pressure of the condenser outlet
  HP1sc       = {job = function() return TP('T',T_cond_sc(), 'P', HP1().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  --state 3: saturated vapor at the evaporator outlet
  HP3         = {job = function() return TP('T',T_evap(),'Q',1,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  --state 3sh: superheated vapor at the pressure of the evaporator outlet
  HP3sh       = {job = function() return TP('T', T_evap_sh(), 'P', HP3().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  --state 2: saturated mixture at the valve outlet, at evaporator pressure and same enthalpy of the subcooled liquid
  HP2         = {job = function() return TP('P',HP3sh().P,'H',HP1sc().H,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- Compressor efficiency as a function of pressure ratio
  eta_c_mech  = {job = "0.85", unit = nil}, -- mechanical efficiency of the compressor
  eta_c_is    = {job = "0.874 - 0.0134 * HP1().P/HP3().P", unit = nil}, -- isentropic efficiency of the compressor
  --state 4is: isentropically compressed and superheated gas state at condenser pressure
  HP4is       = {job = function() return TP('P',HP1().P,'S',HP3sh().S,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --compressor outlet (isentropic properties)
  -- Actual enthalpy at state 4, condenser inlet
  H4          = {job = "HP3sh().H + (HP4is().H - HP3sh().H)/eta_c_is()", unit = 'J/kg'}, --enthalpy at the outlet of the compressor
  --state 4: actual compressed and superheated gas state at condenser inlet
  HP4         = {job = function() return TP('P',HP1sc().P,'H',H4(),substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, 
  -- states of CO2 streams inlet 15°C and outlet 13°C
  CO2_13      = {job = function() return TP('T',T_CO2_13_K,'P',P_CO2_13,substance1,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, -- 
  CO2_15      = {job = function() return TP('T',T_CO2_15_K,'P',P_CO2_15,substance1,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --
  -- Enthalpy change of CO2 from state 15°C to state 13°C, corresponding to the evaporator heat
  HP_Qe       = {job = "(CO2_15().H-CO2_13().H)*m_CO2/1000", unit = 'kW'}, -- heat of evaporation of CO2, 1kg/s, in kW
  -- Mass flow of R1234yf, corresponding to the evaporator heat
  m           = {job = "HP_Qe()*1000/(HP3sh().H - HP2().H)", unit = 'kg/s'}, --kg/s
  -- Condenser heat load, equivalent to the enthalpy change between states 4 and 1sc
  HP_Qc       = {job = "m()*(HP4().H - HP1sc().H)/1000", unit = 'kW'}, -- condenser heat load, kW
  -- Heat pump power consumption and other characteristics
  HP_E        = {job = "m()*(HP4().H - HP3sh().H)/eta_c_mech()/1000", unit = 'kW'}, --compressor power, kW
  T_cond_in   = {job = 'HP4().T-273.15', unit = 'C'}, -- actual superheated T condenser inlet in °C
  T_cond_out  = {job = 'HP1sc().T-273.15', unit = 'C'}, -- actual subcooled T condenser outlet in °C
  --T_evap_lm   = {job = "T_evap()-273.15" , unit = 'C'}, -- T evaporator in °C is assumed constant 
  -- If the actual inlet temperature at the condenser is equal to that of the outlet subcooled liquid, then use the actual Tcond
  -- Otherwise, calculate the logarithmic mean of inlet and outlet temperatures. It could be also calculated as T = delta S/delta H   
  --T_cond_lm   = {job = function() if T_cond_in() == T_cond_out() then return T_cond_in() else return (T_cond_in()-T_cond_out())/math.log((T_cond_in()+273.15)/(T_cond_out()+273.15)) - 273.15 end end, unit = 'C'},
  HP_COP      = {job = "HP_Qc()/HP_E()", unit = nil}, -- HP COP
  --HP_COPth    = {job = "(T_cond_lm()+273.15)/(T_cond_lm()-T_evap_lm())" , unit = nil},   -- HP theoretical COP   
  --eta_HP      = {job = "HP_COP()/HP_COPth()" , unit = nil}, -- second law HP efficiency
-- Investment costs 
  Cinv1       = {job = 'costinv1*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2       = {job = 'costinv2*(i*((1+i)^n)/((1+i)^n-1))*HP_E()', unit = 'Euro/yr'},
}

ET:addLayers {Elec = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {CO2_liq = {type ='ResourceBalance', unit ='kg/s'}} 
ET:addLayers {CO2_vap = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {DistriCost = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {heatSH = {type ='HeatCascade', unit ='kW'}}

ET:addUnit("HP_sh", {type = 'Utility',Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1', Cinv2 = 'Cinv2'}) 
ET["HP_sh"]:addStreams {
  CO2_sh_in = rs({'CO2_vap', 'in', 'massflow'}), -- kg/s
  CO2_sh_out = rs({'CO2_liq', 'out', 'massflow'}), -- kg/s
  Elec_sh = rs({'Elec', 'in', 'HP_E'}), -- kW
  Heat_sh = qt({tin = 'T_cond_in', hin = 'HP_Qc', tout = 'T_cond_out', hout = 0, dtmin = 'dTmin_hpsh', HC='heatSH'}), -- kW
  --heat_distribution = rs({'DistriCost', 'out', 'HP_Qe'}),
}

return ET

