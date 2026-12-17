local osmose = require 'osmose'
local ET = osmose.Model 'CO2_Removal_Selexol_ET'
-- CO2 Removal Model for Syngas produced from co-gasification of plastics and biomass.
-- Authors: Oktay Boztas

ET.inputs = {

    -- Inlet = 19,900 kg/h [H2:58.4, CO:18.0, CH4: 0.5, CO2: 22.8, (mol basis)]

 dtmin_gas={default = 8,unit = 'C'},
 dtmin_liq={default = 5,unit = 'C'},
 dtmin_2ph={default = 2,unit = 'C'},

--=====================================================
  -- PURIFICATION USING SELEXOL
--===================================================== 

  -- Heat streams -- 

    -- Hot streams
  
    purifsyn_h4_ti   = {default = 76, unit = 'C'}, -- 
    purifsyn_h4_to   = {default = 25, unit = 'C'}, --
    purifsyn_h4_ho   = {default = -2.91, unit ='kW'}, -- Recycled gas_corrected
  
    purifsyn_h5_ti   = {default = 84, unit = 'C'}, -- 
    purifsyn_h5_to   = {default = 35, unit = 'C'}, --
    purifsyn_h5_ho   = {default = -102.2, unit ='kW'}, -- CO2 compressor1
  
    purifsyn_h6_ti   = {default = 97, unit = 'C'}, -- 
    purifsyn_h6_to   = {default = 35, unit = 'C'}, --
    purifsyn_h6_ho   = {default = -129.4, unit ='kW'}, -- CO2 compressor2
  
    purifsyn_h7_ti   = {default = 97, unit = 'C'}, -- 
    purifsyn_h7_to   = {default = 35, unit = 'C'}, --
    purifsyn_h7_ho   = {default = -129.8, unit ='kW'}, -- CO2 compressor3
  
  
    -- Cold streams
  
    purifsyn_c5_ti   = {default = 24.6, unit = 'C'}, -- 25
    purifsyn_c5_to   = {default = 25.0, unit = 'C'}, -- 		
    purifsyn_c5_ho   = {default = 73.67, unit ='kW'}, -- Selexol temperature adjustment
  
    -- Electricity streams

    recyclcomp = {default = 2.55, unit ='kW'},
    expander1 = {default = -61.98, unit ='kW'},
    expander2 = {default = -63.09, unit ='kW'},
    expander3 = {default = -34.72, unit ='kW'},
    expander4 = {default = -234.4, unit ='kW'},
    circpump1 = {default = 19.83, unit ='kW'},
    circpump2 = {default = 292.23, unit ='kW'},
    co2comp1 = {default = 124.45, unit ='kW'},
    co2comp2 = {default = 128.94, unit ='kW'},
    co2comp3 = {default = 128.79, unit ='kW'},
  
    -- Mass streams --
    co2captured = {default = 8281, unit ='kg/h'},
    co2captured_molf = {default = 193.8, unit ='kmol/h'},--95.6% molar, 1bar, 35°C  
  
  
    -- nonpurifsyngasdry composition
      -- Aspen molfrac [22.8%CO2, 18.0%CO, 58.4%H2, 0,5%CH4], Aspen massfrac [61.1%CO2, 30.7%CO, 7.2%H2, 0.5%CH4]
    nonpurifsyngasdry = {default = 19849, unit ='kg/h'}, -- Syngas before CO2 capture
    nonpurifsyngasdry_molf = {default = 1210, unit ='kmol/h'}, -- Syngas before CO2 capture
  
  
    -- purifsyngasdry composition
      -- Aspen molfrac [8.9%CO2, 21.2%CO, 69.2%H2, 0.06%CH4], Aspen massfrac [34.3%CO2, 52.0%CO, 12.2%H2, 0.8%CH4]
    purifsyngasdry = {default = 11568, unit ='kg/h'}, -- Syngas after CO2 capture
    purifsyngasdry_molf = {default = 1016, unit ='kmol/h'} -- Syngas after CO2 capture


}

ET.outputs = {

 
  -- Total Electricity Demand -- 
 
    e_demand = {unit='kW',job='recyclcomp + expander1 + expander2 + expander3 + expander4 +circpump1 + circpump2 + co2comp1 + co2comp2 + co2comp3'} -- it should be positive since the selexol expansion does not compensate the demands

 }

--------------------------------------
--              Layers              --
--------------------------------------

ET:addLayers {Raw_Syngas = {type='ResourceBalance', unit = 'kg/h'}} -- Syngas produced
ET:addLayers {Pure_Syngas = {type='ResourceBalance', unit = 'kg/h'}} -- Pure syngas coming out of purification
ET:addLayers {Elec = {type= 'ResourceBalance', unit = 'kW'}} -- Electricity needed for compressors and pumps
ET:addLayers {CO2 = {type='ResourceBalance', unit = 'kg/h'}} -- CO2 removed from raw syngas






ET:addUnit('CO2_Purification', {type = 'Process', Fmin = 1, Fmax = 1, Cost1 = 0, Cost2 = 0, Cinv1 = 0, Cinv2 = 0}) -- Check values
ET['CO2_Purification']:addStreams{

--Inlet of Purification

Syngas_in = rs({'Raw_Syngas', 'in', 'nonpurifsyngasdry'}), --  raw syngas fed into purification
Elec_tot = rs({'Elec', 'in', 'e_demand'}), -- Total electricity needed

-- Outlet of Purification
Syngas_out = rs({'Pure_Syngas', 'out', 'purifsyngasdry'}), -- Pure syngas leaving the system
CO2_purified = rs({'CO2', 'out', 'co2captured'}), -- Pure syngas leaving the system

-- Recycle into Column -- 

recycled_gas = qt({tin = 'purifsyn_h4_ti' , hin = 0, tout = 'purifsyn_h4_to', hout = 'purifsyn_h4_ho', dtmin = 'dtmin_gas', alpha = 1}), -- Hot Stream

-- CO2 Compression Interstage Cooling -- 

interstage1 = qt({tin = 'purifsyn_h5_ti' , hin = 0, tout = 'purifsyn_h5_to', hout = 'purifsyn_h5_ho', dtmin = 'dtmin_gas', alpha = 1}), -- Hot Stream
interstage2 = qt({tin = 'purifsyn_h6_ti' , hin = 0, tout = 'purifsyn_h6_to', hout = 'purifsyn_h6_ho', dtmin = 'dtmin_gas', alpha = 1}), -- Hot Stream
interstage3 = qt({tin = 'purifsyn_h7_ti' , hin = 0, tout = 'purifsyn_h7_to', hout = 'purifsyn_h7_ho', dtmin = 'dtmin_gas', alpha = 1}), -- Hot Stream

-- Selexol Recycle -- 

solexol_T_correction = qt({tin = 'purifsyn_c5_ti' , hin = 0, tout = 'purifsyn_c5_to', hout = 'purifsyn_c5_ho', dtmin = 'dtmin_liq', alpha = 1}) -- Hot Stream


}

return ET