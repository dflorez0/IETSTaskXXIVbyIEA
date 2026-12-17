local osmose = require 'osmose'
local et = osmose.Model 'CCSUnitDACGeoPP_ET'

et.header = {
    name = '',
    displayName = '',
    authors = {'Dareen Dardor, EPFL IPESE research group'},
    developers = {''},
    contributors = {''},
    creation_date = '',
    updates = {''},
    versions = {'1.0'},
    confidentiality = {''},
    title = 'Direct air carbon capture (DAC) unit',
    description = [[DAC unit based on solid sorbents low temperature regeneration (Climeworks' technology), 
    in this version wasteheat from a nearby geothermal powerplant is available "for free" such as the  Hellisheiði 
    Geothermal Power Plant which provides waste heat to Climeworks at 100°c for sorbent regeneration]],
    references = {'Sievert et al. (2024), Young et al. (2023), Gutsch and Leker (2024), Fasihi et al. (2019), Climeworks Buettler et al. (2019), Bernal et al. (2018)'},
    adaptedwith = {},
    notes =  {}
  }


-- Carbon capture unit
et.inputs = {
    SpecPowerCons = {default = 0.25, unit='kWh/kg'}, -- specific pump power consumption in CCS DAC per kgCO2
    SpecHeatCons = {default = 6, unit='MJ/kg'}, -- specific thermal energy consumption in DAC unit per kgCO2
    CO2intake_ref_LOAD = {default = 1000, unit='kg/h'},
    dtmin_gas={default = 8,unit = 'C'},
    dtmin_liq={default = 5,unit = 'C'}, 
    dtmin_2ph={default = 2,unit = 'C'},
    T_regen = {default = 100,unit = 'C'}, -- Solid sorbent bed regeneration temperature
    T_amb = {default = 25,unit = 'C'}, -- Reference ambient temperature (for cooling CO2 down to this point)
    T_geoPP_in = {default = 150,unit = 'C'}, -- Temperature of waste heat available from geothermal powerplant or underground hot water 
    T_geoPP_out = {default = 107.5,unit = 'C'}, -- Minimum outlet temperature after regeneration to maintain delta T min
    delta_P = {default = 100000,unit = 'Pa'}, -- assumed pressure drop in water flow pipe 1 bar
    eta_pump = {default = 0.8,unit = 'P'}, -- typical centrifugal pump efficiency 75-90%
    rho_H2O = {default = 1000,unit = 'kg/m3'}, -- Density of water
    Cp_CO2 = {default = 0.8825,unit = 'kJ/kg C'}, -- average heat capacity of co2 between 25 and 100 degrees from Engineering Toolbox (https://www.engineeringtoolbox.com/carbon-dioxide-d_974.html)
    Cp_H2O = {default = 4.255,unit = 'kJ/kg C'}, -- average heat capacity of saturated liquid water between 100 and 150 degrees from Engineering Toolbox (https://www.engineeringtoolbox.com/specific-heat-capacity-water-d_660.html?vA=107.5&units=C#)
    captureEfficiency = {default = 1,unit = '-'}, -- capture efficiency 100% essentially whatever is absorbed from the air (nothing directly released as there are no stacks involved)
------------------------------
------- ECONOMICS ------------
------------------------------
    Spec_CCSCost = {default = 4562500, unit = 'Eur/tpd'}, -- cost per ton per day of CO2 captured based on mammoth plant and other industrial estimates this cost translates to 1000 €/tCO2 CAPEX which is in agreement with published estimates by ETHZ and Climeworks
    n  = {default = 25, unit = 'year', description = 'Lifetime'},
    i  = {default = 0.06, unit = '-', description = 'interest rate'},
  -- Prices are for current year, no need for CEPCI factor, in the future this can be updated based on technology learning curve and new installations

  }

  et.outputs = {
    CO2AirCaptured_ref_LOAD = {job = 'CO2intake_ref_LOAD*captureEfficiency', unit='kg/h'},
    HeatCons = {unit='kW',job='SpecHeatCons*1000*CO2AirCaptured_ref_LOAD()/3600'}, -- kW
    PowerCons_air = {unit='kW',job='SpecPowerCons*CO2AirCaptured_ref_LOAD()'}, -- kW
    CO2cool = {unit='kW',job='CO2AirCaptured_ref_LOAD()*Cp_CO2*(T_regen-T_amb)/3600'}, -- kW
    GeoPP_water_ref_LOAD = {unit='kg/s',job='HeatCons()/(T_geoPP_in- T_geoPP_out)/Cp_H2O'}, -- kg/s 
    GeoPP_water_Vol_ref_LOAD = {unit='m3/s',job='GeoPP_water_ref_LOAD()/rho_H2O'}, -- m3/s (to convert directly to pumping power)
    PowerCons_Geowater = {unit='kW',job='GeoPP_water_Vol_ref_LOAD()*delta_P/eta_pump/1000'}, -- kW for pumping water for sorbent regeneration
    PowerCons = {unit='kW',job='PowerCons_air()+PowerCons_Geowater()'}, -- kW total power of air blowers and water pumping

------------------------------
------- ECONOMICS ------------
------------------------------ 
    Annuity = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-', },
    Cinv2_CCS = {job = 'Spec_CCSCost*CO2AirCaptured_ref_LOAD()*24/1000*Annuity()', unit = 'Eur/y'}, 

  }
  
  et:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {CO2 = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {Elec = {type= 'ResourceBalance', unit = 'kW'} }
  et:addLayers{DAC = {type ='HeatCascade', unit ='kW'}} --Direct air capture unit specific heat cascade
  et:addLayers{Envair = {type ='HeatCascade', unit ='kW'}} -- to cool CO2 in this same heat cascade so that it can also be pumped again for optimal heat integration in DAC unit 
  
  
  et:addUnit('DACUnit',{type='Utility', Fmin = 0, Fmax = 1000000, Cost1 = 0, Cost2 = 0,Cinv1=0,Cinv2='Cinv2_CCS'})
  et:addUnit('GeoPP',{type='Utility', Fmin = 0, Fmax = 1000000, Cost1 = 0, Cost2 = 0,Cinv1=0,Cinv2=0})
  
  et['DACUnit']:addStreams{
    IntakeCO2 = rs({'EnvCO2Em', 'in', 'CO2intake_ref_LOAD'}),
    NetCapturedCO2 = rs({'CO2', 'out', 'CO2AirCaptured_ref_LOAD'}),
    qt_ccs = qt({tin = 'T_regen', hin = 0, tout='T_regen', hout='HeatCons', dtmin='dtmin_2ph', alpha=1, HC='DAC'}),
    qt_co2_cool = qt({tin = 'T_regen', hin = 'CO2cool', tout='T_amb', hout=0, dtmin='dtmin_gas', alpha=1}), -- in case of geothermal water this heat can be just rejected to default HC to avoid errors with Envair existence 
    PowerCCS = rs({'Elec', 'in', 'PowerCons'}),
  }

  et['GeoPP']:addStreams{

    qt_ccs = qt({tin = 'T_geoPP_in', hin = 'HeatCons', tout='T_geoPP_out', hout=0, dtmin='dtmin_liq', alpha=1, HC='DAC'}),
  }

  return et