local osmose = require 'osmose'
local MC  = require 'equipmentcost.compressors.cost_compressor_rotary'
local pump  = require 'equipmentcost.pumps.cost_pump_centrifugal'
local cost_defaults  = require 'equipmentcost.cost_defaults'
local ET = osmose.model 'CCS_Serp_PreT_ET'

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
  title = 'Serpantine pretreatment for direct carbonation',
  description = [[Mineralization process: Serpantine mineral pretreatment]],
  references = {'R. Castro-Amoedo, J. Granacher, M. Abou Daher and F. Marechal, Energy Environ. Sci., 2023, DOI:10.1039/D3EE01803B.'},
  adaptedwith = {},
  notes =  {}
}


--==============================================================================================
-- ECOINVENT --
--==============================================================================================
ET.software = {'Ecoinvent'}

-- ecoinvent v3.10
local Factory_spold    = '66db6d2c-90a3-54af-8b86-3f8afb9a1f2a_531504af-294f-4b4e-b935-783ed2c616d1'-- magnesium factory construction, RER
local Grinding_spold   = 'c709ce4d-0962-53cf-bf78-409ff6a5bddf_ecaff1a6-6df6-4733-b8cf-9a9206230287' -- rock crushing, RER



-- local Factory_spold    = '1072bac8-0a2c-4639-9d8f-62687132e8f6_531504af-294f-4b4e-b935-783ed2c616d1'-- magnesium factory construction, RER
-- local Grinding_spold   = 'ec00dab0-2b7e-4b1a-b3d3-ed48213c6d0d_ecaff1a6-6df6-4733-b8cf-9a9206230287' -- rock crushing, RER

--==============================================================================================
-- REFERENCES --
-- [1] - Ostovari et al. (Bardow) - Rock ‘n’ use of CO2: carbon footprint of carbon capture and utilization by mineralization, Sustainable Energy and Fuels, Issue 9, 2020;
-- [2] - Sipila, S. Teir, and R. Zevenhoven, “Carbon dioxide sequestration by mineral carbonationliterature review update 2007

--==============================================================================================
ET.inputs = {
  dtmin = {default = 5, unit = 'C'},

  MC_W                      = {default = 382.498, unit = 'kW'}, -- multicompression power
  FG_M                      = {default = 2.418, unit ='t/h'}, -- CO2 in flue gas mass flowrate

  Air_Q1                    = {default = -13.73, unit ='kW'}, -- multistage cooling duties (stage 1) 
  Air_Q2                    = {default = -93.93, unit ='kW'}, -- multistage cooling duties (stage 2) 
  Air_Q3                    = {default = -100.31, unit ='kW'}, -- multistage cooling duties (stage 3) 
  Air_Q4                    = {default = -119.73, unit ='kW'}, -- multistage cooling duties (stage 4) 

  MC_S1_Ti                  = {default = 114.48, unit ='C'}, -- multicompressor stream 1 T_inlet to cooler
  MC_S1_To                  = {default = 95, unit ='C'}, -- multicompressor stream 1 T_outlet from cooler
  MC_S2_Ti                  = {default = 234.2, unit ='C'}, -- multicompressor stream 2 T_inlet to cooler
  MC_S2_To                  = {default = 110, unit ='C'}, -- multicompressor stream 2 T_outlet from cooler
  MC_S3_Ti                  = {default = 253.934, unit ='C'},  -- multicompressor stream 3 T_inlet to cooler
  MC_S3_To                  = {default = 130, unit ='C'}, -- multicompressor stream 3 T_outlet from cooler
  MC_S4_Ti                  = {default = 280.66, unit ='C'}, -- multicompressor stream 4 T_inlet to cooler
  MC_S4_To                  = {default = 144, unit ='C'},  -- multicompressor stream 4 T_outlet from cooler
  
  B5_Ti                     = {default = 25, unit ='C'}, -- Serpantine pretreatment inlet temperature
  B5_To                     = {default = 600, unit ='C'}, -- Serpantine pretreatment outlet temperature
  B5_Q                      = {default = 484.5, unit = 'kW'}, -- Serpantine activation energy
  Serp_M                    = {default = 2, unit = 'ton/h'}, -- Serpantine model mass flowrate

  Cooling_Q                 = {default = 484.5, unit = 'kW'}, -- Serpantine cooling duty

  H3_Ti                     = {default = 29.7, unit ='C'}, -- Serpantine preheating inlet temperature
  H3_To                     = {default = 155, unit ='C'}, -- Serpantine preheating outlet temperature
  H3_Q                      = {default = 109.7275, unit = 'kW'}, -- Serpantine preheating duty
  Pump_Serp                 = {default = 9.578, unit = 'kW'}, -- Serpantine pumping power consumption
  

  Captured_CO2              = {default = 1000, unit = 'kg/h'}, -- reference CO2 mineralization capacity 1 t/h
  Factory_lifetime          = {default = 50, unit = 'y'}, -- Mineralization factory lifetime assumed 50 years

  -- Multicompressor sizing
  Mass_min_MC               = {default = 150, unit = 'kg/h'},
  Mass_max_MC               = {default = 1500, unit = 'kg/h'},
  
  -- Pump sizing 
  Pump_P                    = {default = 100, unit ='barg'},
  Mass_min_Pump             = {default = 0.500, unit = 't/h'},
  Mass_max_Pump             = {default = 30, unit = 't/h'},
  Scaling_min_Pump          = {default = 0, unit = ''}, -- scaling factor for pump unit size
  Scaling_max_Pump          = {default = 10, unit = ''}, -- scaling factor for pump unit size

  -- Economics
  i                         = {default = 0.06, unit = ''}, -- interest rate
  n                         = {default = 25, unit = ''}, -- lifetime
  Op_hours                  = {default = 8760, unit = 'h'}, -- operating hours per year
  CS_material               = {default ='CS', unit =nil}, -- carbon steel material
}

ET.outputs = {
  MCW                 = {job ='MC_W/FG_M', unit ='kWh/t'}, -- Normalized compression power per tonne of CO2 mineralized
  CO2Q1               = {job ='Air_Q1/FG_M', unit ='kWh/t'}, -- Normalized MSC CO2 cooling duty per tonne of CO2 mineralized
  CO2Q2               = {job ='Air_Q2/FG_M', unit ='kWh/t'}, -- Normalized MSC cooling duty per tonne of CO2 mineralized
  CO2Q3               = {job ='Air_Q3/FG_M', unit ='kWh/t'}, -- Normalized MSC cooling duty per tonne of CO2 mineralized
  CO2Q4               = {job ='Air_Q4/FG_M', unit ='kWh/t'}, -- Normalized MSC cooling duty per tonne of CO2 mineralized
  B5Q                 = {job = 'B5_Q/Serp_M', unit = 'kWh/t'}, -- Normalized Serpantine activation energy
  CoolingQ            = {job = 'Cooling_Q/Serp_M', unit = 'kWh/t'},  -- Normalized Serpantine cooling duty

  H3Q                 = {job = 'H3_Q/Serp_M', unit = 'kWh/t'}, -- Normalized Serpantine preheating duty
  PumpSerp            = {job = 'Pump_Serp/Serp_M', unit = 'kWh/t'}, -- Normalized Serpantine pumping power consumption
 

  Annuity             = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-'}, -- annualization factor

 
  mult_factory        = {job = '1000/(Factory_lifetime*Captured_CO2*Op_hours)', unit = '-'}, -- For muliplier to correct between functional unit in ecoinvent and ET sizing factor in OSMOSE
  
  cost_defaults       = {job = function() return cost_defaults() end, unit = nil},

  -- Pump costing
  Fmin_Pump           = {job='PumpSerp()*Mass_min_Pump', unit='kW'}, -- to be used for pump costing
  Fmax_Pump           = {job='PumpSerp()*Mass_max_Pump', unit='kW'},  -- to be used for pump costing
  costMin_Pump        = {job = function() return pump(cost_defaults(options.equipmentcost),CS_material,Fmin_Pump(),Pump_P) end, unit = {Convert = {GR = 'EURO'}}},
  costMax_Pump        = {job = function() return pump(cost_defaults(options.equipmentcost),CS_material,Fmax_Pump(),Pump_P) end,  unit = {Convert = {GR = 'EURO'}}},
  costinv2_Pump       = {job = '(costMax_Pump().GR-costMin_Pump().GR)/(Fmax_Pump()-Fmin_Pump())',unit = 'EURO'},
  costinv1_Pump       = {job = 'costMin_Pump().GR-Fmin_Pump()*costinv2_Pump()', unit = 'EURO'},
  Cinv1_Pump          = {job = 'costinv1_Pump()*Annuity()', unit = 'EURO/yr'},
  Cinv2_Pump          = {job = 'costinv2_Pump()*PumpSerp()*Annuity()', unit = 'EURO/yr'}, -- per t/h of serpentine, the size of the unit: EURO/kW times the kW per t/h

  -- Pump unit
  Fmin_Pump_unit     = {job='Mass_min_Pump*Scaling_min_Pump', unit='kW'}, -- to be used for unit sizing
  Fmax_Pump_unit     = {job='Mass_max_Pump*Scaling_max_Pump', unit='kW'}, -- to be used for unit sizing

  
  --MultiCompressor costing
  Fmin_MC             = {job='MCW()*Mass_min_MC/1000', unit='kW'},
  Fmax_MC             = {job='MCW()*Mass_max_MC/1000', unit='kW'},
  costMin_MC          = {job = function() return MC(cost_defaults(options.equipmentcost), Fmin_MC() , CS_material) end, unit = {Convert = {GR = 'EURO'}}},
  costMax_MC          = {job = function() return MC(cost_defaults(options.equipmentcost), Fmax_MC(), CS_material) end, unit = {Convert = {GR = 'EURO'}}},
  costinv2_MC         = {job = '(costMax_MC().GR-costMin_MC().GR)/(Fmax_MC()-Fmin_MC())', unit = 'EURO'},
  costinv1_MC         = {job = function() if costMin_MC().GR-Fmin_MC()*costinv2_MC() < 0 then return 0 else return costMin_MC().GR-Fmin_MC()*costinv2_MC()  end end, unit = 'EURO'},
  Cinv1_MC            = {job = 'costinv1_MC()*Annuity()', unit = 'EURO/yr'},
  Cinv2_MC            = {job = 'costinv2_MC()*MCW()*Annuity()', unit = 'EURO/yr'}, -- per t/h of CO2, the size of the unit: EURO/kW times the kW per t/h
  

}

ET:addLayers{CO2                  = {type = 'ResourceBalance', unit = 'kg/h'}} 
ET:addLayers{CO2_Min              = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{CO2_elim             = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{DC_Serp_CO2          = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Serp                 = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Grd_Serp             = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Magnetite            = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{PreT_Serp            = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Elec                 = {type = 'ResourceBalance', unit = 'kW'}}
ET:addLayers {CO2CreditLayer = {type= 'ResourceBalance', unit = 'kg/h'}}
ET:addLayers {CO2Fossil = {type= 'ResourceBalance', unit = 'kg/h'}}

ET:addUnit('CO2toCO2_elim',{type='Utility', Fmin = 0, Fmax = 100000, Cost1 =0, Cost2 = 0, Cinv1 = 0, Cinv2 = 0, Impact2 = 0}) -- conversion unit for changing CO2 flow unit from kg (used in other ETs) to tonne (used in mineralization package) 
ET['CO2toCO2_elim']:addStreams({
  CO2          = rs({'CO2', 'in', 1000}),
  CO2_elim     = rs({'CO2_elim', 'out', 1}),})

ET:addUnit('Min_Factory',{type='Utility', Fmin = 0, Fmax = 100000}) -- Minerlization factory indirect impacts 
ET['Min_Factory']:addStreams({
  CO2_Mi    = rs({'CO2_elim', 'in', 1}),
  CO2_Mo    = rs({'DC_Serp_CO2', 'out', 1}),})
ET['Min_Factory']:addImpact({spoldId = Factory_spold, type = 'r', multiplier = 'mult_factory', postLCIA = false})

ET:addUnit('CO2_PreT',{type='Utility', Fmin = 0, Fmax = 10000, Cost1 = 0, Cost2 = 0,  Cinv1 = 'Cinv1_MC', Cinv2 = 'Cinv2_MC'})  -- CO2 pretreatment (compression and interstage cooling)
ET['CO2_PreT']:addStreams({
  CO2_Mi    = rs({'DC_Serp_CO2', 'in', 1}),
  CO2_Mo    = rs({'CO2_Min', 'out', 1}),
  Comp      = rs({'Elec', 'in', 'MCW'}),

  Stage1    = qt({tin ='MC_S1_Ti', hin= 0, tout='MC_S1_To', hout='CO2Q1', dtmin = 'dtmin'}),
  Stage2    = qt({tin ='MC_S2_Ti', hin= 0, tout='MC_S2_To', hout='CO2Q2', dtmin = 'dtmin'}),
  Stage3    = qt({tin ='MC_S3_Ti', hin= 0, tout='MC_S3_To', hout='CO2Q3', dtmin = 'dtmin'}),
  Stage4    = qt({tin ='MC_S4_Ti', hin= 0, tout='MC_S4_To', hout='CO2Q4', dtmin = 'dtmin'}),})

ET:addUnit('Grinding',{type='Utility', Fmin = 0, Fmax = 10000, Impact2 = 0})  -- Serpantine grinding unit
ET['Grinding']:addStreams({
  Serp_Market  = rs({'Serp', 'in', 1}),
  Serp_Grinded = rs({'Grd_Serp', 'out', 0.9}),
  Magnetite    = rs({'Magnetite', 'out', 0.1}),
  Elec         = rs({'Elec', 'in', 83}),
}) -- [2] 
ET["Grinding"]:addImpact({spoldId = Grinding_spold, type = 'r', multiplier = 10000, postLCIA = false})

ET:addUnit('Serp_PreT',{type='Utility', Fmin = 'Fmin_Pump_unit', Fmax = 'Fmax_Pump_unit', Cost1 = 0, Cost2 = 0, Cinv1 = 'Cinv1_Pump', Cinv2 = 'Cinv2_Pump', Impact2 = 0}) -- Serpantine pretreatment: activation, cooling, preheating, and pumping to carbonation reactor
ET['Serp_PreT']:addStreams({
  Act_Serp       = rs({'Grd_Serp', 'in', 1}),
  PreT_Serp      = rs({'PreT_Serp', 'out', 1}),
  Activation_Q   = qt({tin = 'B5_Ti', hin = 0, tout = 'B5_To', hout = 'B5Q', dtmin ='dtmin'}),
  PreT_Q         = qt({tin = 'H3_Ti', hin = 0, tout = 'H3_To', hout = 'H3Q', dtmin='dtmin'}),
  Cooling        = qt({tin = 'B5_To', hin = 'CoolingQ', tout = 'B5_Ti', hout = 0, dtmin='dtmin'}),
  Pump_W         = rs({'Elec', 'in', 'PumpSerp'}),})


return ET