--[[
Authors : Raluca Suciu et al, Towards energy-autonomous cities using CO2 networks and Power to Gas storage
References: Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle
Revisited by M.Kermani, Daniel Florez-Orrego 

This ET considers a temperature of underground water of 10°C
--]]

local osmose  = require 'osmose'
local math    = require 'math'
local ET      = osmose.Model 'CO2_network_CP'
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
	title = 'CO2 network central plant',
	description = [[CO2 network central plant]],
	references = {''},
	adaptedwith = {},
	notes =  {}
  }


ET.inputs = {
  --  T_evap =  2C 
  --  T_cond =  14C subcooled to 13C
  substance     = {default = {'R1234yf'}, unit = nil},
  substance1    = {default = {'CO2'}, unit = nil},
  comp          = {default = {1}, unit = nil},
  tool          = {default = 'coolprop', unit = nil},
  T_CO2_13      = {default = 13, unit = 'C'},    -- temperature liquid CO2
  T_CO2_13_K    = {default = 286.15, unit = 'K'},    -- temperature liquid CO2
  T_CO2_15      = {default = 15, unit = 'C'},    -- temperature vapor CO2
  T_CO2_15_K    = {default = 288.15, unit = 'K'},   -- temperature vapor CO2
  P_CO2_13      = {default = 5100000, unit = 'Pa'},  -- pressure liquid CO2
  P_CO2_15      = {default = 5000000, unit = 'Pa'}, -- pressure vapor CO2
  m_CO2         = {default = 1, unit = 'kg/s'}, -- reference CO2 massflow
  heat_CO2      = {default = 186.4, unit = 'kW'},  -- enthalpy of evaporation CO2 from 13°C to 15°C at 50 bar
  T_ugw        = {default = 7.5, unit = 'C'}, -- temperature of the undergroud water

  dTmin_wc      = {default = 3.5, unit = 'C'}, -- dtmin water/CO2
  dTmin_rc      = {default = 3, unit = 'C'}, -- dtmin refrigerant/CO2 (here refrig is hotter)
  dTmin_cp   = {default = 1.5, unit = 'C'}, -- dtmin central plant contribution
  dT_superheat  = {default = 2, unit = 'C'}, -- dt of CO2 superheating
  dT_subcool    = {default = 1, unit = 'C'}, -- dt of CO2 subcooling

  ---------------------
  ----- Economics -----
  ---------------------
  costinv1          = {default = 5680, unit = 'Euro'},
  costinv2          = {default = 1240, unit = 'Euro/kW'}, -- heat pump per kWee
  costinv1_hex      = {default = 215, unit = 'Euro'}, -- Henchoz (2015)
  costinv2_hex      = {default = 56, unit = 'Euro/kW'},
  costinv1_co2network  = {default = 710342, unit = 'EUR'},
  costinv2_co2network  = {default = 2549, unit = 'EUR/kW'},
  i                 = {default = 0.06, unit = nil},
  n                 = {default = 40, unit = nil},
}

ET.outputs = {
  T_evap      = {job = "T_ugw + 273.15 - dTmin_wc - dT_superheat", unit = 'K'}, -- 2°C in K
  T_evap_sh   = {job = "T_evap() + dT_superheat", unit = 'K'}, -- 4°C in K
  T_evapC      = {job = "T_evap()-273.15", unit = 'C'}, -- 2°C
  T_evap_shC   = {job = "T_evap_sh()-273.15", unit = 'C'}, -- 4°C

  T_cond      = {job = "T_CO2_15 + 273.15 + dTmin_rc + dT_subcool" , unit = 'K'}, -- Tcond in K of R1234yf (non-safe side, increased by a dTmin_rc)
  T_cond_sc   = {job = "T_cond() - dT_subcool", unit = 'K'}, -- Tsubcool in K of R1234yf (safe side, only for properties calculation)
  T_condC =  {job = "T_cond()-273.15", unit = 'C'}, -- 19°C
  T_cond_scC =  {job = "T_cond_sc()-273.15", unit = 'C'}, -- 13°C

  -- Enthalpy of CO2: 
  --state 1: saturated liquid at the condenser outlet 
  HP1         = {job = function() return TP('T',T_cond(),'Q',0,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, -- condensation end (saturated liquid)
  --state 1s: subcooled liquid at the condenser outlet 
  HP1sc       = {job = function() return TP('T',T_cond_sc(), 'P', HP1().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --condensation end (subcooled)
  --state 3: saturated vapor at the evaporator outlet 
  HP3         = {job = function() return TP('T',T_evap(),'Q',1,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --evaporator outlet (saturated vapour)
  --state 3s: superheated vapor at the compressor inlet 
  HP3sh       = {job = function() return TP('T', T_evap_sh(), 'P', HP3().P, substance, comp, tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --evaporator outlet (superheated)
  --state 2: saturated mixture at the valve outlet, at evaporator pressure and same enthalpy of the subcooled liquid
  HP2         = {job = function() return TP('P',HP3sh().P,'H',HP1sc().H,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --(isenthalpic) expansion valve outlet
  -- efficiencies [Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle]
  eta_c_mech  = {job = "0.85", unit = nil}, -- mechanical efficiency of the compressor
  eta_c_is    = {job = "0.874 - 0.0134 * HP1().P/HP3().P", unit = nil}, -- isentropic efficiency of the compressor
  --state 4is: isentropically compressed and superheated gas state at condenser pressure
  HP4is       = {job = function() return TP('P',HP1().P,'S',HP3sh().S,substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --compressor outlet (isentropic properties)
  -- Actual enthalpy at state 4, condenser inlet  
  H4          = {job = "HP3sh().H + (HP4is().H - HP3sh().H)/eta_c_is()", unit = 'J/kg'}, --enthalpy at the outlet of the compressor
  --state 4: actual compressed and superheated gas state at condenser inlet
  HP4         = {job = function() return TP('P',HP1sc().P,'H',H4(),substance,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --condensor inlet
  -- states of CO2 streams inlet 15°C and outlet 13°C
  CO2_13      = {job = function() return TP('T',T_CO2_13_K,'P',P_CO2_13,substance1,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, -- 
  CO2_15      = {job = function() return TP('T',T_CO2_15_K,'P',P_CO2_15,substance1,comp,tool) end, unit = {P = 'Pa', T = 'K', D = 'kg/m^3', H = 'J/kg', S = 'J/kg/K', A = 'm/s', V = 'Pa*s', Q = 'kg/kg'}}, --
  -- Enthalpy change of CO2 from state 15°C to state 13°C, corresponding to the evaporator heat
  HP_Qc       = {job = "(CO2_15().H-CO2_13().H)*m_CO2/1000", unit = 'kW'}, -- heat of evaporation of CO2, 1kg/s, in kW
  -- Mass flow of CO2, corresponding to the evaporator heat
  m_refrig = {job = "HP_Qc()*1000/(HP4().H - HP1sc().H)", unit = 'kg/s'}, -- mass flow of R1234yf
  HP_E        = {job = "m_refrig()*(HP4().H - HP3sh().H)/eta_c_mech()/1000", unit = 'kW'}, --compressor power 
  HP_Qe       = {job = "m_refrig()*(HP3sh().H - HP2().H)/1000", unit = 'kW'}, --evaporator heat load 
  --T_evap_lm   = {job = "T_evap()-273.15" , unit = 'C'}, 
  --T_cond_lm   = {job = "T_cond()-273.15" , unit = 'C'}, 
  HP_COP      = {job = "HP_Qc()/HP_E()", unit = nil}, -- Heat pump theoretical COP
  -- HP_COPth    = {job = "(T_cond_lm()+273.15)/(T_cond_lm()-T_evap_lm())" , unit = nil},   -- COP theoretical heating (T_c/(T_h-T_c))
  -- eta_HP      = {job = "HP_COP()/HP_COPth()" , unit = nil},   -- second law HP efficiency

---------------------
-- Economic --
---------------------
  Cinv1       = {job = 'costinv1*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2       = {job = 'costinv2*HP_E()*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv1_hex   = {job = 'costinv1_hex*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2_hex   = {job = 'costinv2_hex*HP_Qc()*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv1_co2network   = {job = 'costinv1_co2network*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2_co2network   = {job = 'costinv2_co2network*1*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'}, -- CO2 network per 1 kW of heat flow rate in the pipes

}

ET:addLayers {Elec = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {CO2_liq = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {CO2_vap = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {DistriCost = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {heatCP = {type ='HeatCascade', unit ='kW'}}
-- This layer is used to send the waste heat to the city (connected to the CO2 network CP)
ET:addLayers {LGWH2HP = {type ='HeatCascade', unit ='kW'}} -- Initially send it to waste sink after plant heating
--ET:addLayers {DefaultHeatCascade = {type ='HeatCascade', unit ='kW'}} -- From DefaultHeatCascade to CP of CO2 network



--====================================================================================================================--
-- Indirect heat exchange to the Central Plant using CP Heat Pump to recover waste heat at the lowest temperature Tgw --
--====================================================================================================================--

-- LGWH2HP to CP at the lowest temperature
ET:addUnit("LGWH2HPToCP",{type = 'Utility', Fmin = 0, Fmax = 100000}) -- used to exchange heat with the LGWH2HP via the CO2 network central plant
ET["LGWH2HPToCP"]:addStreams{
  HeatFromLGWH2HP = qt({tin ='T_ugw', hin =0, tout ='T_ugw', hout ='HP_Qe', dtmin ='dTmin_cp', HC='LGWH2HP'}),  -- collects waste heat from the LGWH2HP @ lake temp
  LGWH2HPToCentral = qt({tin ='T_ugw', hin ='HP_Qe', tout ='T_ugw', hout =0, dtmin ='dTmin_cp', HC='heatCP'}) -- delivers waste heat to the CP @ lake temp
}


-- World to CP at the lowest temperature
ET:addUnit("DefaultHCToCP",{type = 'Utility', Fmin = 0, Fmax = 100000}) -- used to exchange heat with the DefaultHeatCascade via the CO2 network central plant
ET["DefaultHCToCP"]:addStreams{
  HeatFromDefaultHC = qt({tin ='T_ugw', hin =0, tout ='T_ugw', hout ='HP_Qe', dtmin ='dTmin_cp'}),  -- collects waste heat from the DefaultHeatCascade @ lake temp
  DefaultHCToCentral = qt({tin ='T_ugw', hin ='HP_Qe', tout ='T_ugw', hout =0, dtmin ='dTmin_cp', HC='heatCP'}) -- delivers waste heat to the CP @ lake temp
}


--====================================================================================================================--
-- Direct heat exchange to the Central Plant using heat exchanger to recover waste heat at the lowest temperature Tgw --
--====================================================================================================================--


-- To allow for direct heat from LGWH2HP
ET:addUnit("LGWH2HPToCP_direct", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 0, Cinv2 = 0}) -- During the winter, the central plant absorbs heat from the process directly via a heat exchanger and evaporates CO2
ET["LGWH2HPToCP_direct"]:addStreams {
  CO2_cp_in = rs({'CO2_liq', 'in', 'm_CO2'}), -- liquid inlet
  CO2_cp_out = rs({'CO2_vap', 'out', 'm_CO2'}), -- vapor outlet---> the enthalpy of evaporation of CO2 is equal to ...
  Heat_cp_in= qt({tin ='T_condC', hin =0, tout ='T_condC', hout ='HP_Qc', dtmin ='dTmin_cp',HC='LGWH2HP'}),  -- ... for 1 kg/s of CO2 evaporation, in kW, at minimum 19C
}


-- To allow for direct heat from Default HC
ET:addUnit("DefaultHCToCP_direct", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 0, Cinv2 = 0}) -- During the winter, the central plant absorbs heat from the process directly via a heat exchanger and evaporates CO2
ET["DefaultHCToCP_direct"]:addStreams {
  CO2_cp_in = rs({'CO2_liq', 'in', 'm_CO2'}), -- liquid inlet
  CO2_cp_out = rs({'CO2_vap', 'out', 'm_CO2'}), -- vapor outlet---> the enthalpy of evaporation of CO2 is equal to ...
  Heat_cp_in= qt({tin ='T_condC', hin =0, tout ='T_condC', hout ='HP_Qc', dtmin ='dTmin_cp'}),  -- ... for 1 kg/s of CO2 evaporation, in kW, at minimum 19C
}


--====================================================================================================================--
-- Central Plant Heat Pump to recover to recover waste heat at the lowest temperature Tgw either from process or lake --
--====================================================================================================================--


-- Waste heat absorbed by the evaporator of the CP heat pump  (either from lake or from process waste heat)
-- note that the condenser side is not explicitly shown (condenser heat is given by h_CO2liq-hCO2vap), however the temperature difference between the condenser
-- and the CO2 evaporating must still be guaranteed (T_cond() must include a dtmin between R1234yf and CO2)
ET:addUnit("CP_winter", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1', Cinv2 = 'Cinv2'}) -- During the winter, the central plant absorbs heat from the lake using Central HP as well as process waste heat
ET["CP_winter"]:addStreams {
  CO2_cp_in = rs({'CO2_liq', 'in', 'm_CO2'}), -- liquid inlet
  CO2_cp_out = rs({'CO2_vap', 'out', 'm_CO2'}), -- vapor outlet---> the enthalpy of evaporation of CO2 is equal to ...
  Elec_cp_in = rs({'Elec', 'in', 'HP_E'}), -- the power consumption in the compressor, ...
  Heat_cp_in= qt({tin ='T_evapC', hin =0, tout ='T_evap_shC', hout ='HP_Qe', dtmin ='dTmin_cp',HC='heatCP'}),  -- ... plus the heat absorption in the evaporator , 
}


-- Caractérisation de l’aquifère superficiel de la plaine du Rhône entre Sierre et Evionaz – Glenz
-- Température des eaux souterraines - Schürch 2018
ET:addUnit("WinterLake",{type = 'Utility', Fmin = 0, Fmax = 100000}) -- a large provider of heat at 7.5°C (reduces to 6°C with dTmin_cp)
ET["WinterLake"]:addStreams{
  Lake_winter = qt({tin ='T_ugw', hin ='HP_Qe', tout ='T_ugw', hout =0, dtmin ='dTmin_cp',HC='heatCP'})  -- provides heat from a large reservoir, the lake , 
}


--====================================================================================================================--
--Direct heat exchange from the Central Plant using heat exchanger to reject waste heat at the lowest temperature Tgw --
--====================================================================================================================--


-- Waste heat released by the evaporator of the CP heat pump
ET:addUnit("CP_summer", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1_hex', Cinv2 = 'Cinv2_hex'}) -- During the summer, the central plant release heat to the lake using HEX
ET["CP_summer"]:addStreams {
  CO2_cp_in = rs({'CO2_vap', 'in', 'm_CO2'}), -- vapor inlet
  CO2_cp_out = rs({'CO2_liq', 'out', 'm_CO2'}), -- liquid outlet, because during the summer, the objective is release waste heat
  Heat_cp_out= qt({tin ='T_CO2_15', hin ='HP_Qc', tout ='T_CO2_13', hout =0, dtmin ='dTmin_cp',HC='heatCP'}),  -- This is the actual temperature variation of the CO2 while cooling, and not the temperature variation of the R1234yf condenser , 
  Lake_summer = qt({tin ='T_ugw', hin =0, tout ='T_ugw', hout ='HP_Qc', dtmin ='dTmin_cp',HC='heatCP'})  -- The lake takes the waste heat during the summer , 
}


--[[ -- To verify again with the piping cost (at high pressure) either as a incremental factor of the water based system or as a function of the heat distributed
-- Only used for collecting the costing of the district heating network
ET:addUnit("DistriPipes", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1_co2network', Cinv2 = 'Cinv2_co2network'})
ET["DistriPipes"]:addStreams {
  heat_distribution = rs({'DistriCost', 'in', 1}),
}]]




-- MK Adaptations: remove period from Units_Use_t

-- if it operates in winter mode, it does not operate in summer mode


ET:addEquations {
  Unit_use1 = {
    statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[CP_winter,t] + Units_Use_t[CP_summer,t] <= 1;",
    param = {},
    addToProblem = 1,
    type ='ampl'
  }}
 

-- if it operates in the summer mode, or equivalently, excess waste heat from the city, do not consider using waste heat from the process  
ET:addEquations {
    Unit_use2 = {
      statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[LGWH2HPToCP,t] + Units_Use_t[CP_summer,t] <= 1;",
      param = {},
      addToProblem = 1,
      type ='ampl'
}}

ET:addEquations {
  Unit_use3 = {
    statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[DefaultHCToCP,t] + Units_Use_t[CP_summer,t] <= 1;",
    param = {},
    addToProblem = 1,
    type ='ampl'
}}

-- if it operates in the summer mode, or equivalently, excess waste heat from the city, do not consider using waste heat from the process  
  ET:addEquations {
    Unit_use4 = {
      statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[LGWH2HPToCP_direct,t] + Units_Use_t[CP_summer,t] <= 1;",
      param = {},
      addToProblem = 1,
      type ='ampl'
}}

ET:addEquations {
  Unit_use5 = {
    statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[DefaultHCToCP_direct,t] + Units_Use_t[CP_summer,t] <= 1;",
    param = {},
    addToProblem = 1,
    type ='ampl'
}}


-- if it operates in the summer mode, or equivalently, excess waste heat from the city, do not consider using the lake as a heat supplier (but as a sink)
ET:addEquations {
  Unit_use6 = {
    statement = "subject to constraint_unit_use_CP{t in TIME}: \n\t Units_Use_t[WinterLake,t] + Units_Use_t[CP_summer,t] <= 1;",
    param = {},
    addToProblem = 1,
    type ='ampl'
}}

return ET

