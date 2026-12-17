--[[
Authors : Raluca Suciu et al, Towards energy-autonomous cities using CO2 networks and Power to Gas storage, In Proceedings of ECOS 2016, Portoroz, Slovenia, June 19-23, 2016.
References: Li et al. - Performance characteristics of R1234yf ejector-expansion refrigeration cycle
Revisited by M.Kermani, Daniel Florez-Orrego 
--]]

local osmose  = require 'osmose'
local ET      = osmose.Model 'CO2_network_AC'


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
	title = 'CO2 network air conditioning',
	description = [[CO2 network air conditioning]],
	references = {''},
	adaptedwith = {},
	notes =  {}
  }

ET.inputs = {
  Q_ac          = {default = 186.4, unit = 'kW'}, -- evaporation heat at desired conditions
  mass_CO2      = {default = 1, unit = 'kg/s'}, -- scaled to 1kg/s
  T_CO2_13      = {default = 13, unit = 'C'},    -- temperature liq CO2
  T_CO2_15      = {default = 15, unit = 'C'},    -- temperature vap CO2
  dTmin_ac      = {default = 4, unit = 'C'},    -- dTmin contribution AC
  --------------------
  -----ECONOMICS -----
  --------------------
  costinv1_hex  = {default = 215, unit = 'Euro'}, -- Henchoz "Performance and profitability" (2015): 221-235
  costinv2_hex  = {default = 56, unit = 'Euro/kW'}, -- per unit of kWth
  i             = {default = 0.06, unit = nil},
  n             = {default = 40, unit = nil},
}

ET.outputs = {
  T_in      = {job = "T_CO2_13", unit = 'C'},
  T_out     = {job = "T_CO2_15", unit = 'C'},
  Cinv1_hex = {job = 'costinv1_hex*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
  Cinv2_hex = {job = 'costinv2_hex*Q_ac*(i*((1+i)^n)/((1+i)^n-1))', unit = 'Euro/yr'},
}

ET:addLayers {CO2_liq = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {CO2_vap = {type ='ResourceBalance', unit ='kg/s'}}
ET:addLayers {DistriCost = {type ='ResourceBalance', unit ='kW'}}
ET:addLayers {heatAC = {type ='HeatCascade', unit ='kW'}}

ET:addUnit("HE_ac", {type = 'Utility', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0,Cinv1 = 'Cinv1_hex', Cinv2 = 'Cinv2_hex'})
ET["HE_ac"]:addStreams {
  CO2_ac_in = rs({'CO2_liq', 'in', 'mass_CO2'}), -- kg/s
  CO2_ac_out = rs({'CO2_vap', 'out', 'mass_CO2'}), -- kg/s
  Heat_ac = qt({tin = 'T_in', hin = 0, tout = 'T_out', hout = 'Q_ac', dtmin = 'dTmin_ac', HC='heatAC'}),
  --heat_distribution = rs({'DistriCost', 'out', 'Q_ac'}),
}

return ET

