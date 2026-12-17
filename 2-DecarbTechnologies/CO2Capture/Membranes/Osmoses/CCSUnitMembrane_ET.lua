local osmose = require 'osmose'
local et = osmose.Model 'CCSUnitMembrane_ET'

et.header = {
    name = '',
    displayName = '',
    authors = {'Dareen Dardor, EPFL IPESE research group'},
    developers = {''},
    contributors = {'Daniel Flórez-Orrego'},
    creation_date = '',
    updates = {''},
    versions = {'1.0'},
    confidentiality = {''},
    title = 'Post-combustion carbon capture unit using membranes',
    description = [[Post-combustion carbon capture unit based on aqualung hollow fiber membrane technology]],
    references = {'aqualung website: https://aqualung-cc.com/, Janakiram et. al (https://doi.org/10.1016/j.cej.2020.127405)'},
    adaptedwith = {},
    notes =  {}
  }


-- Carbon capture unit
et.inputs = {
    SpecPowerCons = {default = 0.35, unit='kWh/kg'}, -- specific electricity consumption for vacuum of 0.4 Ref: (M-B Hägg et al. / Energy Procedia 114 ( 2017 ) 6150 – 6165)
    SpecComprPower = {default = 0.024, unit='kWh/kg'}, -- specific electricity consumption for recompression of permeate from 0.4 bar to 1 bar Aspen plus
    CO2intake_ref_LOAD = {default = 1000, unit='kg/h'},
    captureEfficiency = {default = 0.9,unit = '-'}, -- reported membrane recovery of 90%
   -- product purity reported at 95mol% CO2 (i.e. 97mass%) balance is incompressible N2 vented when CO2 is liquified

------------------------------
------- ECONOMICS ------------
------------------------------
    Spec_CCSCost = {default = 45000, unit = 'Eur/tpd'}, -- cost per ton of CO2 captured per day Ref: (M-B Hägg et al. / Energy Procedia 114 ( 2017 ) 6150 – 6165)
    n  = {default = 25, unit = 'year', description = 'Lifetime'},
    i  = {default = 0.06, unit = '-', description = 'interest rate'},
    CEPCI_2020  = {default = 596.2,    unit = '-', description = 'actual CEPCI'},
    CEPCI_2017  = {default = 567.5,    unit = '-', description = 'CEPCI 2017'},

  }

  et.outputs = {
    CO2fuelReleased_ref_LOAD = {job = 'CO2intake_ref_LOAD*(1-captureEfficiency)', unit='kg/h'},
    CO2fuelCaptured_ref_LOAD = {job = 'CO2intake_ref_LOAD*captureEfficiency', unit='kg/h'},
    PowerCons = {unit='kW',job='(SpecPowerCons+SpecComprPower)*CO2fuelCaptured_ref_LOAD()'}, -- kW
    -- PowerCons includes membrane vacuum generation and permeate recompression

------------------------------
------- ECONOMICS ------------
------------------------------ 
    Annuity = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-', },
    Cinv2_CCS = {job = 'Spec_CCSCost*CO2fuelCaptured_ref_LOAD()*24/1000*(CEPCI_2020/CEPCI_2017)*Annuity()', unit = 'Eur/y'}, 

  }
  
  et:addLayers {CO2inFlueGas = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {CO2 = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {Elec = {type= 'ResourceBalance', unit = 'kW'} }
  
  
  et:addUnit('CCSPostMemb',{type='Utility', Fmin = 0, Fmax = 1000000, Cost1 = 0, Cost2 = 0,Cinv1=0,Cinv2='Cinv2_CCS'})
  
  et['CCSPostMemb']:addStreams{
    IntakeFlueGas = rs({'CO2inFlueGas', 'in', 'CO2intake_ref_LOAD'}),
    NetEmissionFuel = rs({'EnvCO2Em', 'out', 'CO2fuelReleased_ref_LOAD'}),
    NetCapturedFuel = rs({'CO2', 'out', 'CO2fuelCaptured_ref_LOAD'}),
    PowerCCS = rs({'Elec', 'in', 'PowerCons'}),
  }

  return et