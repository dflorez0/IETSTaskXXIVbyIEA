local osmose = require 'osmose'
local et = osmose.Model 'CCSUnitCryo_ET'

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
    title = 'Post-combustion carbon capture unit using cryogenic separation',
    description = [[Post-combustion carbon capture unit black box model based cryogenic packed bed developing technology]],
    references = {'Song et. al (https://doi.org/10.1016/j.rser.2018.11.018), Tuinier et al. (https://doi.org/10.1016/j.ijggc.2010.11.011)'},
    adaptedwith = {},
    notes =  {}
  }


-- Carbon capture unit
et.inputs = {
    SpecPowerCons = {default = 1, unit='kWh/kg'}, -- specific electricity consumption 1.8 MJrefrig/kgCO2 i.e. 3.6 MJelect/kgCO2 Tuinier et al. 
    CO2intake_ref_LOAD = {default = 1000, unit='kg/h'},
    captureEfficiency = {default = 0.99,unit = '-'}, -- reported recovery of 99%
   -- product purity reported at 99.99% CO2 by mass

------------------------------
------- ECONOMICS ------------
------------------------------
    Spec_CCSCost  = {default = 50e6/1000, unit = 'Euro/(tpdCO2)'}, -- Similar to cryogenic ASU unit costs, Ref:Technical & Cost Comparison of Laterite Treatment Processes Part 3 - Dry https://www.researchgate.net/publication/290390987_Technical_Cost_Comparison_of_Laterite_Treatment_Processes_Part_3
    i = {default = 0.06, unit = nil},
    n = {default = 25, unit = nil},
    CEPCI_2020  = {default = 596.2,    unit = '-', description = 'actual CEPCI'},
    CEPCI_2014  = {default = 576.1,    unit = '-', description = 'CEPCI 2014'},

  }

  et.outputs = {
    CO2fuelReleased_ref_LOAD = {job = 'CO2intake_ref_LOAD*(1-captureEfficiency)', unit='kg/h'},
    CO2fuelCaptured_ref_LOAD = {job = 'CO2intake_ref_LOAD*captureEfficiency', unit='kg/h'},
    PowerCons = {unit='kW',job='SpecPowerCons*CO2fuelCaptured_ref_LOAD()'}, -- kW

------------------------------
------- ECONOMICS ------------
------------------------------ 
    Annuity = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-', },
    Cinv2_CCS = {job = 'Spec_CCSCost*CO2fuelCaptured_ref_LOAD()*24/1000*(CEPCI_2020/CEPCI_2014)*Annuity()', unit = 'Eur/y'}, 

  }
  
  et:addLayers {CO2inFlueGas = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {CO2 = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {Elec = {type= 'ResourceBalance', unit = 'kW'} }
  
  
  et:addUnit('CCSPostCryo',{type='Utility', Fmin = 0, Fmax = 1000000, Cost1 = 0, Cost2 = 0,Cinv1=0,Cinv2='Cinv2_CCS'})
  
  et['CCSPostCryo']:addStreams{
    IntakeFlueGas = rs({'CO2inFlueGas', 'in', 'CO2intake_ref_LOAD'}),
    NetEmissionFuel = rs({'EnvCO2Em', 'out', 'CO2fuelReleased_ref_LOAD'}),
    NetCapturedFuel = rs({'CO2', 'out', 'CO2fuelCaptured_ref_LOAD'}),
    PowerCCS = rs({'Elec', 'in', 'PowerCons'}),
  }

  return et