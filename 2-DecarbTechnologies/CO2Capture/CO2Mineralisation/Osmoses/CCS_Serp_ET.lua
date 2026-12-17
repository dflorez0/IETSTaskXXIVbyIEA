local osmose = require 'osmose'
local ET = osmose.model 'CCS_Serp_ET'

ET.header = {
  name = '',
  displayName = '',
  authors = {'Rafal Amoedo and Mouhannad Abou Daher'},
  developers = {''},
  contributors = {'Dareen Dardor'},
  creation_date = '',
  updates = {''},
  versions = {'2.0'},
  confidentiality = {''},
  title = 'Mineralization using serpantine in direct carbonation reactor',
  description = [[Mineralization using serpantine in direct carbonation reactor]],
  references = {'R. Castro-Amoedo, J. Granacher, M. Abou Daher and F. Marechal, Energy Environ. Sci., 2023, DOI:10.1039/D3EE01803B.'},
  adaptedwith = {},
  notes =  {}
}


--==============================================================================================
-- REFERENCES --
-- [1] - Ostovari et al. (Bardow) - Rock ‘n’ use of CO2: carbon footprint of carbon capture and utilization by mineralization, Sustainable Energy and Fuels, Issue 9, 2020;
-- [2] - Sipila, S. Teir, and R. Zevenhoven, “Carbon dioxide sequestration by mineral carbonationliterature review update 2007
-- [3] - W.J.J. Huijgen et al. / Energy Conversion and Management 48 (2007) 1923–1935
--==============================================================================================

ET.inputs = {  
  dtmin = {default = 5, unit = 'C'},

  R_T                       = {default = 155, unit = 'C'}, -- direct carbonation reactor temperature
  R_Q                       = {default = -1116.31, unit ='kW'}, -- exothermic heat of carbonation reaction 
  R_M                       = {default = 0.856, unit ='ton/h'}, -- mass flow rate of CO2 to mineralization reactor
  R_To                      = {default = 25, unit = 'C'}, -- Target outlet temperature of minerals from reactor MgCO3 and SiO2
  R_Qo                      = {default = 108.6, unit ='kW'}, -- Cooling duty for minerals leaving reactor
  CO2Min_ref_LOAD           = {default = 1, unit ='t/h'}, -- reference CO2 mineralization load

  Reactor_eff               = {default = 0.735, unit = '%'}, -- direct carbonation reactor efficiency, this is used to increase consumption amount of serpantine required for mineralization
  PostProcessing_Elec       = {default = 53, unit ='kW'}, -- Solid liquid separation power consumption, e.g. hydrocyclone

 ------------------------------
------- ECONOMICS ------------
------------------------------

  FmaxReactor               = {default = 100, unit ='-'},
  FminReactor               = {default = 0, unit ='-'},
  i                         = {default = 0.06, unit = ''}, -- interest rate
  n                         = {default = 25, unit = ''}, -- reactor lifetime
  Op_hours                  = {default = 8760, unit = 'h'}, -- operating hours per year
  Spec_Reactor_Cost = {default = 58400, unit = 'Eur/tpd'}, -- reactor cost per ton per day of CO2 sequestered ref [3] 58,400 €/(tCO2/day),,,,,old was: 1355 Eur/tpd mistake in scale of reference
  CEPCI_2020  = {default = 596.2,    unit = '-', description = 'actual CEPCI'}, -- chemical engineering price index correction 2020
  CEPCI_2007  = {default = 525.4,    unit = '-', description = 'CEPCI 2007'}, -- chemical engineering price index correction 2007






}

ET.outputs = {
  Serpentine_mass              = {job = '2.1/Reactor_eff', unit = 't/h'}, -- Serpantine mass requirements for carbonation reaction based on stoichiometric ratio corrected by efficiency
  RQ                           = {job = 'R_Q/R_M', unit ='kWh/t'}, -- Normalized exothermic heat of carbonation reaction per unit mass of mineralized CO2
  RQo                          = {job = 'R_Qo/R_M', unit ='kWh/t'}, -- Normalized cooling duty for minerals leaving reactor per unit mass of mineralized CO2


 
  ------------------------------
------- ECONOMICS ------------
------------------------------ 
  Annuity = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-', }, -- annualization factor
  Cinv2_Reactor = {job = 'Spec_Reactor_Cost*CO2Min_ref_LOAD*24*(CEPCI_2020/CEPCI_2007)*Annuity()', unit = 'Eur/y'}, -- annualized variable invetment cost of direct carbonation reactor

}


ET:addLayers{CO2_Min              = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{PreT_Serp            = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{MgCO3                = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{SiO2                 = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{MgCO3_Prd            = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{SiO2_Prd             = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{NaCl                 = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{NaHCO3               = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{CO2inject            = {type = 'ResourceBalance', unit = 'kg/h'}}
ET:addLayers{Elec                 = {type = 'ResourceBalance', unit = 'kW'}}

ET:addUnit('Carbonation',{type='Utility', Fmin = 'FminReactor', Fmax = 'FmaxReactor', Cost1 = 0, Cost2 = 0 , Cinv1 = 0, Cinv2 = 'Cinv2_Reactor', Impact2 = -1000}) -- direct carbonation reactor
ET['Carbonation']:addStreams({
  MgO_Mi          = rs({'PreT_Serp', 'in', 'Serpentine_mass'}), -- Serpantine mass requirements per tonne of mineralized CO2
  CO2_Mi          = rs({'CO2_Min', 'in', 1}),
  -- CO2_Min_Seq     = rs({'CO2inject', 'out', 1000}), -- information layer to give credits for mineralization, eventually there is no credit only less tax for capturing
  MgCO3_Mo        = rs({'MgCO3_Prd', 'out', 1.916}), -- mineral products
  SiO2_Mo         = rs({'SiO2_Prd', 'out', 0.91}), -- mineral products
  NaCl_Mi         = rs({'NaCl', 'in', 0.4067}), -- solvent input
  NaHCO3_Mi       = rs({'NaHCO3', 'in', 0.3738}), -- solvent input
  Heat            = qt({tin = 'R_T', hin = 0, tout = 'R_T', hout = 'RQ', dtmin ='dtmin'}), -- exothermic heat of reaction
  Post_Processing = rs({'Elec','in','PostProcessing_Elec'}),}) -- Solid liquid separation power consumption, e.g. hydrocyclone


ET:addUnit('MgCO3_Conv',{type='Utility', Fmin = 0, Fmax = 10000}) -- Cooling of MgCO3 from reactor temperature to 25°C
ET['MgCO3_Conv']:addStreams({
  MgCO3_Mi  = rs({'MgCO3_Prd', 'in', 1}),
  MgCO3_Mo  = rs({'MgCO3', 'out', 1}),
  Heat      = qt({tin = 'R_T', hin = 'RQo', tout = 'R_To', hout = 0, dtmin ='dtmin'}),})

ET:addUnit('SiO2_Conv',{type='Utility', Fmin = 0, Fmax = 100000}) -- Cooling of SiO2 from reactor temperature to 25°C
ET['SiO2_Conv']:addStreams({
  SiO2_Mi  = rs({'SiO2_Prd', 'in', 1}),
  SiO2_Mo  = rs({'SiO2', 'out', 1}),
  Heat     = qt({tin = 'R_T', hin = 'RQo', tout = 'R_To', hout = 0, dtmin ='dtmin'}),})


return ET
