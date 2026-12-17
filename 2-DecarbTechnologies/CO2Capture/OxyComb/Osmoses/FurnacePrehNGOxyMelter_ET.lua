local osmose = require 'osmose'
local et = osmose.Model 'FurnacePrehNGOxyMelter_ET'

et.header = {
  name = '',
  displayName = '',
  authors = {'Daniel Flórez-Orrego, EPFL IPESE research group'},
  developers = {''},
  contributors = {''},
  creation_date = '',
  updates = {''},
  versions = {'1.0'},
  confidentiality = {''},
  title = 'Natural gas oxycombustion furnace for melter with CO2 recycle',
  description = [[Natural gas oxycombustion furnace for melter with CO2 recycle]],
  references = {''},
  adaptedwith = {},
  notes =  {}
}

et.inputs = { 
  dtmin_radiation={default = 2,unit = 'C'}, 
  dtmin_convection={default = 8,unit = 'C'}, 
  dtmin_2ph={default = 2,unit = 'C'},
  dtmin_0 = {default = 0,unit = 'C'},

  Tad={default = 2810, unit = 'C'}, -- consider changing this temperature depending on fuel type, Hysys and https://www.thoughtco.com/flame-temperatures-table-607307
  To={default = 25, unit = 'C'},  -- Tamb = To = Tchemicalreference
  Trad={default = 1100, unit = 'C'}, -- This is a convention, 1100
  Troof = {default = 1000, unit = 'C'}, -- Account for lower chimeney temperature, in an hourly resolution, it could vary as well
  Tstack={default = 100, unit = 'C'},  -- safe side, no dewpoint 1 bar
  Trecycl={default = 30, unit = 'C'}, -- CO2 recycling temperature
  Twall = {default = 60, unit = 'C'},  --
  Tloss = {default = 30, unit = 'C'},  --
  
  MWoxy={default = 32, unit = ''},  -- molecular weight of O2 
  MWfuel = {default = 16, unit = ''},  -- molecular weight of fuel
  MWCO2 = {default = 44, unit = ''},  -- molecular weight of CO2
  HHV ={default = 55500, unit = ''},   -- kJ/kg methane HHV @ 25°C,1 bar initially LHV 50000
  molratst = {default = 2, unit = '' }, -- CH4 stoich molar oxygen to fuel ratio 
  a = {default=1.02, unit=''}, -- kgoxy_act/kgoxy_st, excess oxygen flow ratio 
  -- CH4 + a*2(O2) --> CO2 + 2H2O + 2(a-1)O2
  
  cpo2 = {default=1.02, unit=''}, --kJ/kg.K heat capacity @400°C,1bar 
  cpng = {default=2.304, unit=''}, --kJ/kg.K heat capacity methane @530°C,1bar 
  cpco2 = {default=1.2, unit=''}, --kJ/kg.K heat capacity methane @530°C,1bar
  Tprin = {default=800, unit='C'}, -- To <= preheating temperature < Trad
  --OBS: Preheating above the pinch has no net useful effect
  --Thus, preheating must be below the pinch temperature of the remaining process.
  --losses={default = 0.03, unit = ''}, -- 3% of losses
  
  Furnace_natGas_LOAD={default = 1000, unit = 'kW'}, -- *400 = maximum furnace capacity

  --recyCO2toFuel = {default = 534/16, unit = ''},-- kgCO2/kgFuel, amount of CO2 recirculated per amount of fuel
  --recyCO2toProdCO2 = {default = 534/44, unit = ''},-- kgCO2recycled/kgCO2produced
  recyCO2factor = {default = 0, unit = ''},-- 8.5 kgCO2recycled/kgCO2produced multiply by the produced stoich CO2 prod to reduce oxyfuel temperature -- was factor of 1
  -- WARNING: Too high recycling factor may lead to non-convergence

  walllossfactor = {default = 0.15, unit = ''}, -- walllossfactor + hotgasescfactor < 1
  hotgasescfactor = {default = 0.07, unit = ''}, -- refers to hot gas escape,, 0.2 old
  
------------------------------
------- ECONOMICS ------------
------------------------------
  inst2avgratio = {default = 2.5, unit = '-'}, -- installed to average power ratio inferred from the measured consumption of natural gas
  Spec_heaterOxyCost_installed = {default = 250, unit = 'Eur/kW'},
  n  = {default = 25, unit = 'year', description = 'Lifetime'},
  i  = {default = 0.06, unit = '-', description = 'interest rate'},
  CEPCI_2020  = {default = 596.2,    unit = '-', description = 'actual CEPCI'},

}

et.outputs = {

  -- stoichiometric oxygen mass ratio, for all useful, wall loss or gas escape loss heats
  v = {unit='',job='molratst*MWoxy/MWfuel'}, -- kgoxygen_stoich/kgfuel, stoichiometric oxygen mass ratio -- fuel dependent
  CO2ToFuelratio = {unit = '', job= 'MWCO2*1/MWfuel/1'}, -- kgCO2/kgFuel -- fuel dependent
  
  -- Specific for the useful heat
  cpg = {unit='',job='Furnace_natGas_LOAD/(Tad-To)'},  -- stoich Cp kW/K ------------ WATCHOUT FOR EACH FUEL IS DIFFERENT TAD AIR AND TAD OXY
  Tad_corr = {unit='C',job='To+(Furnace_natGas_LOAD/(cpg()+(cpo2*(a-1)*v()*Furnace_natGas_LOAD/HHV)+(cpco2*recyCO2factor*CO2ToFuelratio()*Furnace_natGas_LOAD/HHV)))'}, -- K + kW/kW/K
  cpg_corr = {unit='',job='Furnace_natGas_LOAD/(Tad_corr()-To)'}, -- excessoxygen cp reduce slope, kW/K  

  Q_radiation = {unit='kW',job='(Furnace_natGas_LOAD*(Tad_corr()-Trad)/(Tad_corr()-To))'}, -- i.e.= cpg_corr*(Tad_corr()-Trad)
  Q_convroof = {unit='kW',job='(Furnace_natGas_LOAD*(Trad-Troof)/(Tad_corr()-To))'}, -- i.e.= cpg_corr*(Trad-Troof)
  Q_convrecov = {unit='kW',job='(Furnace_natGas_LOAD*(Troof-Tstack)/(Tad_corr()-To))'}, -- i.e.= cpg_corr()*(Troof-Tstack)
  Q_preh = {unit='kW',job='cpo2*v()*Furnace_natGas_LOAD/HHV*(Tprin-To)'}, -- only stoich oxygen preheating load
  Q_stack = {unit='kW',job='cpg_corr()*(Tstack-To)'}, -- stack losses = Furnace_natGas_LOAD*(Tstack-To)/(Tad_corr()-To)
  Q_radpreh = {unit='kW',job='Q_preh()+Q_radiation()'}, -- To add the preheating to the heat of radiation. The prehating increases the heat above Trad 
 
  -- Specific for the wall loss heat
  Furnace_natGas_WALL = {unit='',job='walllossfactor*Furnace_natGas_LOAD/(1-walllossfactor-hotgasescfactor)'},
  cpg_wl = {unit='',job='Furnace_natGas_WALL()/(Tad-To)'},  -- stoich Cp kW/K ------------ WATCHOUT FOR EACH FUEL IS DIFFERENT TAD AIR AND TAD OXY
  Tad_corr_wl = {unit='C',job='To+(Furnace_natGas_WALL()/(cpg_wl()+(cpo2*(a-1)*v()*Furnace_natGas_WALL()/HHV)+(cpco2*recyCO2factor*CO2ToFuelratio()*Furnace_natGas_WALL()/HHV)))'}, -- K + kW/kW/K
  cpg_corr_wl = {unit='',job='Furnace_natGas_WALL()/(Tad_corr_wl()-To)'}, -- excessoxygen cp reduce slope, kW/K
  
  Q_radiation_wl = {unit='kW',job='(Furnace_natGas_WALL()*(Tad_corr_wl()-Trad)/(Tad_corr_wl()-To))'}, -- i.e.= cpg_corr*(Tad_corr()-Trad)
  Q_convroof_wl = {unit='kW',job='(Furnace_natGas_WALL()*(Trad-Troof)/(Tad_corr_wl()-To))'}, -- i.e.= cpg_corr*(Trad-Troof)
  Q_convrecov_wl = {unit='kW',job='(Furnace_natGas_WALL()*(Troof-Tstack)/(Tad_corr_wl()-To))'}, -- i.e.= cpg_corr()*(Trad-Tstack)
  Q_preh_wl = {unit='kW',job='cpo2*v()*Furnace_natGas_WALL()/HHV*(Tprin-To)'}, -- only stoich oxygen preheating load
  Q_stack_wl = {unit='kW',job='cpg_corr_wl()*(Tstack-To)'}, -- stack losses = Furnace_natGas_LOAD*(Tstack-To)/(Tad_corr()-To)
  Q_radpreh_wl = {unit='kW',job='Q_preh_wl()+Q_radiation_wl()'}, -- To add the preheating to the heat of radiation. The prehating increases the heat above Trad   
  
  -- Specific for the hot gas escape loss heat
  Furnace_natGas_ESC = {unit='',job='hotgasescfactor*Furnace_natGas_LOAD/(1-walllossfactor-hotgasescfactor)'},
  cpg_ae = {unit='',job='Furnace_natGas_ESC()/(Tad-To)'},  -- stoich Cp kW/K ------------ WATCHOUT FOR EACH FUEL IS DIFFERENT TAD AIR AND TAD OXY
  Tad_corr_ae = {unit='C',job='To+(Furnace_natGas_ESC()/(cpg_ae()+(cpo2*(a-1)*v()*Furnace_natGas_ESC()/HHV)+(cpco2*recyCO2factor*CO2ToFuelratio()*Furnace_natGas_ESC()/HHV)))'}, -- K + kW/kW/K
  cpg_corr_ae = {unit='',job='Furnace_natGas_ESC()/(Tad_corr_ae()-To)'}, -- excessoxygen cp reduce slope, kW/K
  
  Q_radiation_ae = {unit='kW',job='(Furnace_natGas_ESC()*(Tad_corr_ae()-Trad)/(Tad_corr_ae()-To))'}, -- i.e.= cpg_corr*(Tad_corr()-Trad)
  Q_convroof_ae = {unit='kW',job='(Furnace_natGas_ESC()*(Trad-Troof)/(Tad_corr_ae()-To))'}, -- i.e.= cpg_corr*(Trad-Troof)
  Q_convrecov_ae = {unit='kW',job='(Furnace_natGas_ESC()*(Troof-Tstack)/(Tad_corr_ae()-To))'}, -- i.e.= cpg_corr()*(Trad-Tstack)
  Q_preh_ae = {unit='kW',job='cpo2*v()*Furnace_natGas_ESC()/HHV*(Tprin-To)'}, -- only stoich oxygen preheating load
  Q_stack_ae = {unit='kW',job='cpg_corr_ae()*(Tstack-To)'}, -- stack losses = Furnace_natGas_LOAD*(Tstack-To)/(Tad_corr()-To)
  Q_radpreh_ae = {unit='kW',job='Q_preh_ae()+Q_radiation_ae()'}, -- To add the preheating to the heat of radiation. The prehating increases the heat above Trad   
  Q_total_ae = {unit='kW',job='Q_preh_ae()+Q_radiation_ae()+Q_convroof_ae()+Q_convrecov_ae()+Q_stack_ae()'},

  -- Total energy demand
  Q_demand = {unit='kW',job='Furnace_natGas_LOAD+Furnace_natGas_WALL()+Furnace_natGas_ESC()'}, -- in kW
  -- Q_demand = {unit='kW',job='Furnace_natGas_LOAD/(1-losses)'}, -- in kW

------------------------------
---------- OXYGEN ------------
------------------------------
  Oxygen = {unit='kg/h',job='Q_demand()/HHV*v()*a*3600'}, -- kgfuel/s * kgoxy_st/kgfuel * kgoxy_act/kgoxy_st

------------------------------
------- EMISSIONS ------------
------------------------------
TotalCO2Flow = {unit='kg/h',job='Q_demand()/HHV*3600*MWCO2/MWfuel'}, -- kg/h CO2, total amount of CO2 produced, fuel dependent, note 1 kmol of CO2 per kmol fuel
EmitCO2Flow = {unit='kg/h',job='Furnace_natGas_ESC()/HHV*3600*MWCO2/MWfuel'}, -- kg/h CO2, emitted CO2 with escape hot gas, fuel dependent
CaptureCO2Flow = {unit='kg/h',job='(Q_demand()-Furnace_natGas_ESC())/HHV*3600*MWCO2/MWfuel'}, -- kg/h CO2, captured CO2 from stack, fuel dependent

------------------------------
------- ECONOMICS ------------
------------------------------ 
  Annuity = {job = '(i*(i+1)^n)/((i+1)^n-1)',unit = '-', },
  Spec_heaterOxyCost = {job = 'inst2avgratio*Spec_heaterOxyCost_installed', unit = 'Eur/kW'},
  Cinv2_NGOxyFur   = {job = 'Spec_heaterOxyCost()*Q_demand()*(CEPCI_2020/CEPCI_2020)*Annuity()', unit = 'Eur/y'},

  --[[
  kWKFlue_Oxytest = {job = 'cpg()', unit = 'KW/K'},
  kWKO2_Oxytest = {job = 'cpo2*(a-1)*v()*Furnace_natGas_LOAD/HHV', unit = 'KW/K'},
  kWKCO2_Oxytest = {job = 'cpco2*recyCO2factor*CO2ToFuelratio()*Furnace_natGas_LOAD/HHV', unit = 'KW/K'},
]]
}

et:addLayers {CH4_LP       = {type = 'ResourceBalance', unit ='kW'}}
et:addLayers {CH4 = {type= 'ResourceBalance', unit = 'kW'} }
et:addLayers {CO2inFlueGas = {type= 'ResourceBalance', unit = 'kg/h'} } -- emitted CO2 with the gas escaping losses
et:addLayers {oxyvent = {type= 'ResourceBalance', unit = 'kg/h'}} -- consumption of oxygen at low pressure
et:addLayers {CO2 = {type= 'ResourceBalance', unit = 'kg/h'} } -- captured facilitated by a post-oxycombustion separation
et:addLayers {LGWH = {type ='HeatCascade', unit ='kW'}} -- Initially send it to waste sink after plant heating
et:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'} }

et:addLayers {Melter = {type ='HeatCascade', unit ='kW'}} 

--[[ debugging
et:addLayers {OxyFueltest_Q = {type ='HeatCascade', unit ='kW'}} -- Initially send it to waste sink after plant heating
et:addLayers {OxyFueltest_Qwall = {type ='HeatCascade', unit ='kW'}} -- Initially send it to waste sink after plant heating
et:addLayers {OxyFueltest_Flue = {type ='ResourceBalance', unit ='kW/K'}} -- Initially send it to waste sink after plant heating
et:addLayers {OxyFueltest_O2 = {type ='ResourceBalance', unit ='kW/K'}} -- Initially send it to waste sink after plant heating
et:addLayers {OxyFueltest_CO2 = {type ='ResourceBalance', unit ='kW/K'}} -- Initially send it to waste sink after plant heating
]]

et:addUnit('NGOxy_FurnaceMelter',{type='Utility', Fmin = 0, Fmax = 400, Cost1 = 0, Cost2 = 0, Cinv1=0, Cinv2='Cinv2_NGOxyFur'}) -- provide enough hot utility 

et["NGOxy_FurnaceMelter"]:addStreams({
  
  -- useful heat
  radiationGas = qt{tin = 'Trad', hin = 'Q_radpreh', tout = 'Trad', hout = 0, dtmin = 'dtmin_radiation',HC='Melter', alpha=1}, -- HC='Melter' hot stream -- alpha in kW/kgK
  rooftempGas = qt{tin = 'Trad', hin = 'Q_convroof', tout = 'Troof', hout = 0, dtmin = 'dtmin_convection',HC='Melter', alpha=1}, -- HC='Melter'  hot stream -- alpha in kW/kgK
  convrecGas = qt{tin = 'Troof', hin = 'Q_convrecov', tout = 'Tstack', hout = 0, dtmin = 'dtmin_convection', alpha=1}, -- hot stream -- alpha in kW/kgK
  stackGas = qt{tin = 'Tstack', hin = 'Q_stack', tout = 'Trecycl', hout = 0, dtmin = 'dtmin_2ph', alpha=1}, -- hot stream -- alpha in kW/kgK, stack cooling NEEDED FOR OxyCCS
  preheatLoad = qt{tin = 'To', hin = 0, tout = 'Tprin', hout = 'Q_preh', dtmin = 'dtmin_convection', alpha=1}, -- cold stream -- alpha in kW/kgK
  
  --wall loss heat
  radiationGas_wl = qt{tin = 'Tloss', hin = 'Q_radpreh_wl', tout = 'Tloss', hout = 0, dtmin = 'dtmin_0', HC='LGWH', alpha=1}, -- HC='LGWH', hot stream -- alpha in kW/kgK
  rooftempGas_wl = qt{tin = 'Tloss', hin = 'Q_convroof_wl', tout = 'Tloss', hout = 0, dtmin = 'dtmin_0',HC='LGWH', alpha=1}, -- HC='LGWH', hot stream -- alpha in kW/kgK
  convrecGas_wl = qt{tin = 'Troof', hin = 'Q_convrecov_wl', tout = 'Tstack', hout = 0, dtmin = 'dtmin_convection', alpha=1}, -- hot stream -- alpha in kW/kgK
  stackGas_wl = qt{tin = 'Tstack', hin = 'Q_stack_wl', tout = 'Trecycl', hout = 0, dtmin = 'dtmin_2ph', alpha=1}, -- hot stream -- alpha in kW/kgK, stack cooling NEEDED FOR OxyCCS
  preheatLoad_wl = qt{tin = 'To', hin = 0, tout = 'Tprin', hout = 'Q_preh_wl', dtmin = 'dtmin_convection', alpha=1}, -- cold stream -- alpha in kW/kgK


  -- escape hot gas loss heat
  ---radiationGas_ae = qt{tin = 'Trad', hin = 'Q_radpreh_ae', tout = 'Trad', hout = 0, dtmin = 'dtmin_radiation', HC='LGWH', alpha=1}, -- hot stream -- alpha in kW/kgK
  -- rooftempGas_ae = qt{tin = 'Trad', hin = 'Q_convroof_ae', tout = 'Troof', hout = 0, dtmin = 'dtmin_convection',HC='LGWH', alpha=1}, -- hot stream -- alpha in kW/kgK
  ---convrecGas_ae = qt{tin = 'Troof', hin = 'Q_convrecov_ae', tout = 'Tstack', hout = 0, dtmin = 'dtmin_convection', HC='LGWH', alpha=1}, -- hot stream -- alpha in kW/kgK
  ---stackGas_ae = qt{tin = 'Tstack', hin = 'Q_stack_ae', tout = 'To', hout = 0, dtmin = 'dtmin_2ph', alpha=1, HC='LGWH'}, -- hot stream -- alpha in kW/kgK
  escHotGasloss = qt{tin = 'Tloss', hin = 'Q_total_ae', tout = 'Tloss', hout = 0, dtmin = 'dtmin_0', alpha=1, HC='LGWH'}, --HC='LGWH'-- ROOF T -- hot stream -- alpha in kW/kgK
  preheatLoad_ae = qt{tin = 'To', hin = 0, tout = 'Tprin', hout = 'Q_preh_ae', dtmin = 'dtmin_convection', alpha=1}, -- cold stream -- alpha in kW/kgK

  -- Mass streams
  NatGasOxyFurn = rs({'CH4_LP', 'in', 'Q_demand'}), -- kW of natural gas
  NGOxyfurnCO2emit = rs({'EnvCO2Em', 'out', 'EmitCO2Flow'}), -- should go directly to venting not CO2 in flue gas. If not CCS, it is vented, but if CCS, then could be captured. CHANGE
  NGOxyfurnCO2capt = rs({'CO2', 'out', 'CaptureCO2Flow'}),
  O2oxyComb = rs({'oxyvent', 'in', 'Oxygen'}), -- low pressure oxygen at 1 bar/30°C


})


-- ==================================== --
-------  Imports decompression  ----------
-- ==================================== --

et:addUnit('Decompression_CH4', {type = 'Utility', Fmin = 0, Fmax = 1000000, Cost1 = 0, Cost2 = 0, Cinv1 = 0, Cinv2 = 0, Impact1 =0, Impact2 =0})
et['Decompression_CH4']:addStreams({
  CH4_presgas_in   = rs({'CH4', 'in', 1}), -- in kW
  CH4_decomp_out   = rs({'CH4_LP', 'out', 1}) -- in kW
})


--[[
et:addUnit('NGOxy_Client',{type='Process', Mult=1, Cost1 = 0, Cost2 = 0, Cinv1=0, Cinv2=0}) -- testing oxycombustion furnace useful heat layer
et["NGOxy_Client"]:addStreams({
  OxyTestStream = qt{tin = 20, hin = 0, tout = 200, hout = 1000, dtmin = 'dtmin_0',HC='OxyFueltest_Q', alpha=1}, -- hot stream -- alpha in kW/kgK
})


et:addUnit('NGOxy_Client2',{type='Utility', Fmin=0, Fmax=10, Cost1 = 0, Cost2 = 0, Cinv1=0, Cinv2=0}) -- testing oxycombustion furnace wall layer
et["NGOxy_Client2"]:addStreams({
  OxyTestStream = qt{tin = 20, hin = 0, tout = 21, hout = 1000, dtmin = 'dtmin_0',HC='OxyFueltest_Qwall', alpha=1}, -- hot stream -- alpha in kW/kgK
})


et:addUnit('NGOxy_ClientkWK',{type='Process', Mult=1, Cost1 = 0, Cost2 = 0, Cinv1=0, Cinv2=0}) -- testing oxycombustion furnace
et["NGOxy_ClientkWK"]:addStreams({
  NatGasOxytestkWK_Flue = rs({'OxyFueltest_Flue', 'in', 'kWKFlue_Oxytest'}), 
  NatGasOxytestkWK_O2 = rs({'OxyFueltest_O2', 'in', 'kWKO2_Oxytest'}),
  NatGasOxytestkWK_CO2 = rs({'OxyFueltest_CO2', 'in', 'kWKCO2_Oxytest'}),
})

et:addUnit('NGOxy_Dummy',{type='Utility', Fmin=0, Fmax=2, Cost1 = 0, Cost2 = 0, Cinv1=0, Cinv2=0}) -- testing oxycombustion furnace
et["NGOxy_Dummy"]:addStreams({
  NatGasOxytestkWK_Flue = rs({'OxyFueltest_Flue', 'out', 'kWKFlue_Oxytest'}), 
  NatGasOxytestkWK_O2 = rs({'OxyFueltest_O2', 'out', 'kWKO2_Oxytest'}),
  NatGasOxytestkWK_CO2 = rs({'OxyFueltest_CO2', 'out', 'kWKCO2_Oxytest'}),
})
]]



return et
