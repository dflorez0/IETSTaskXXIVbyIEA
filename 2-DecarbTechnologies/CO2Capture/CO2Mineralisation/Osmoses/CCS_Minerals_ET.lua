local osmose = require 'osmose'
local ET = osmose.Model 'CCS_Minerals'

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
  title = 'Mineralization market for minerals',
  description = [[Market for minerals containing costs and impacts of different material used in the mineralization process]],
  references = {'R. Castro-Amoedo, J. Granacher, M. Abou Daher and F. Marechal, Energy Environ. Sci., 2023, DOI:10.1039/D3EE01803B.'},
  adaptedwith = {},
  notes =  {}
}


--==============================================================================================
-- References
--[1] - W. O'Connor et al, Aqueous Mineral Carbonation: Mineral Availability, Pretreatment, Reaction Parametrics, and Process Studies, 2005;
--[2] - Espen Eikeland et al, Optimized Carbonation of Magnesium Silicate Mineral for CO2 Storage, ACS Appl. Mater. Interfaces 2015, 7, 5258−5264;
--[3] - The GLosten Associates, Sodium Hydroxide (NaOH) Practicality Study, 2010;
--[4] - Pasquier et al. Technical and economic evaluation of a mineral carbonation process using southern Quebec mining wastes for CO2 sequestration... Volume 50, July 2016, 147-157, Int. Jour of Greenhouse gas control;
--[5] - Ostovari et al. (Bardow) - Rock ‘n’ use of CO2: carbon footprint of carbon capture and utilization by mineralization, Sustainable Energy and Fuels, Issue 9, 2020;
--[6] - Castro-Amaedo et al. on the role of system integration for co2 capture and mineralization (https://doi.org/10.1039/D3EE01803B)

--==============================================================================================
--==============================================================================================

ET.software = {'Ecoinvent'}

-- new ecoinvent v3.10
local Mining_spold         = 'e0bdb1af-8c15-5bf3-a4de-d5c09d3b9abe_cf8c95e1-aa88-4d23-9d83-065a935387d3' -- limestone quarry operation, CH, (Author: Daniel Kellenberger (obsolete) active) (Ref:1kg)-- There is no specific for serpentine... it goes limestone
local SiO2_prod_spold      = 'aebf1140-55eb-5f75-b3bc-7bdbd12e5756_c5299a8e-d4b4-409c-9826-e8ae9e37c03d' -- cement production, Portland, CH, (Author: Michael Elias Boesch active) (Ref: 1 kg)
local Magnetite_prod_spold = 'b56d700b-b1ea-5ca2-9dfe-3e98f2b595c8_bb73c354-cfef-4666-8d3d-195a5b7e5436'-- market for magnetite, GLO, (Author: [Current User] inactive) (ref: 1 kg)
local MgCO3_prod_spold     = 'aebf1140-55eb-5f75-b3bc-7bdbd12e5756_c5299a8e-d4b4-409c-9826-e8ae9e37c03d'-- Magnesite non-available in eco-invent; eventually could be used to replace cement on a given proportion.
local NaCl_spold           = 'e8d7ec90-c179-5f18-8ec8-2091a0b74609_dae62135-2e34-4b47-bed2-e2ea1e137cd8'  -- market for sodium chloride, brine solution, GLO
local NaHCO3_spold         = 'b037a7ad-a531-5216-a784-13ac5a3c7714_8e265e9a-93c4-40e8-9a08-0763758bcf70'  -- market for sodium percarbonate, powder, RER (sodium bicarbonate not available in this version of ecoinvent)
local Train_spold          = '96b8d86d-76bc-5500-b159-6ae084327b91_0ace02fa-eca5-482d-a829-c18e46a52db4'-- transport, freight train, electricity, CH
local Truck_spold          = '6533d34e-cc17-54ed-8cbb-98ccfc8108b7_f9895e44-5657-47fc-8eec-a4985e2bce2e' -- market for transport, freight, lorry 16-32 metric ton, EURO3, RER





ET.inputs = {    -- market
    i = {default = 0.06, unit = ''}, -- interest rate
    n = {default = 25, unit = ''}, -- lifetime

    Serpentine_cost     = {default =  24, unit = 'EURO/t'}, -- [6] SI tables
    MgCO3_value         = {default = -200,unit = 'EURO/t'}, -- according to [4], Table 1  
  	SiO2_value          = {default = -50, unit = 'EURO/t'}, -- according to Ecoinvent for cement Portland (0.0541EURO/kg)

  	Magnetite_value     = {default = -30, unit = 'EURO/t'},  -- according to [4], Table 1
    NaCl_cost           = {default = 120, unit = 'EURO/t'}, -- sigma aldrich and honeywell and [6] SI tables
    NaHCO3_cost         = {default = 375, unit = 'EURO/t'}, -- [6] SI tables and Chem analyst 2024: https://www.chemanalyst.com/Pricing-data/sodium-bicarbonate-1186 
    Truck_distance      = {default = 60, unit = 'km'},
    Train_distance      = {default = 240, unit = 'km'},

-- -- Uncomment in case products are just disposed use zero values
-- MgCO3_value         = {default = 0,unit = 'EURO/t'}, -- according to [4], Table 1 
-- SiO2_value          = {default = 0, unit = 'EURO/t'}, -- according to Ecoinvent for cement Portland (0.0541EURO/kg)
-- Magnetite_value     = {default = 0, unit = 'EURO/t'},  --  according to [4], Table 1

}

ET:addLayers{MgCO3                = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Serp                 = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{SiO2                 = {type = 'ResourceBalance', unit = 't/h'}} 
ET:addLayers{NaCl                 = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{NaHCO3               = {type = 'ResourceBalance', unit = 't/h'}}
ET:addLayers{Magnetite            = {type = 'ResourceBalance', unit = 't/h'}}

ET:addUnit('Serp_Mrkt',{type='Utility', Fmin = 0, Fmax = 100000, Cost2 = 'Serpentine_cost'})
ET['Serp_Mrkt']:addStreams({Serp_Mrkt  = rs({'Serp', 'out', 1}),})
ET['Serp_Mrkt']:addImpact({spoldId = Mining_spold, type = 'r', multiplier = 1000, postLCIA = false})
ET['Serp_Mrkt']:addImpact({spoldId = Train_spold, type = 'r', multiplier = 'Train_distance', postLCIA = false})
ET['Serp_Mrkt']:addImpact({spoldId = Truck_spold, type = 'r', multiplier = 'Truck_distance', postLCIA = false})

ET:addUnit('NaCl_Mrkt',{type='Utility', Fmin = 0, Fmax = 1000000, Cost2 = 'NaCl_cost'})
ET['NaCl_Mrkt']:addStreams({NaCl_Mrkt  = rs({'NaCl', 'out', 1}),}) 
ET['NaCl_Mrkt']:addImpact({spoldId = NaCl_spold, type = 'r', multiplier = 1000, postLCIA = false})

ET:addUnit('NaHCO3_Mrkt',{type='Utility', Fmin = 0, Fmax = 1000000, Cost2 = 'NaHCO3_cost'})
ET['NaHCO3_Mrkt']:addStreams({NaHCO3_Mrkt  = rs({'NaHCO3', 'out', 1}),}) 
ET['NaHCO3_Mrkt']:addImpact({spoldId = NaHCO3_spold, type = 'r', multiplier = 1000, postLCIA = false})

ET:addUnit('MgCO3_Sink',{type='Utility', Fmin = 0, Fmax = 1000000, Cost2 = 'MgCO3_value'})
ET['MgCO3_Sink']:addStreams({ MgCO3   = rs({'MgCO3','in', 1}), })
ET["MgCO3_Sink"]:addImpact({spoldId = MgCO3_prod_spold, type = 'r', multiplier = -500, postLCIA = false}) -- reference in Impact/kg -> conversion to Impact/ton * 0.50 (substitution credit - assumption)



ET:addUnit('SiO2_Sink',{type='Utility', Fmin = 0, Fmax = 1000000,  Cost2 = 'SiO2_value'})
ET['SiO2_Sink']:addStreams({Sink_SiO2  = rs({'SiO2', 'in', 1})})
ET["SiO2_Sink"]:addImpact({spoldId = SiO2_prod_spold, type = 'r', multiplier = -950, postLCIA = false}) -- reference in Impact/kg -> conversion to Impact/ton * 0.95-- According to Bardow [5] it replaces only 95% m/m


ET:addUnit('Magnetite_Sink',{type='Utility', Fmin = 0, Fmax = 1000000, cost2 = 'Magnetite_value'})
ET['Magnetite_Sink']:addStreams({Magnetite    = rs({'Magnetite', 'in', 1})})
ET["Magnetite_Sink"]:addImpact({spoldId = Magnetite_prod_spold, type = 'r', multiplier = -1000, postLCIA = false})


return ET
