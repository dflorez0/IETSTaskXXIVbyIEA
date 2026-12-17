local osmose = require 'osmose'
local et = osmose.Model 'CCSUnit_ET'

et.header = {
    name = '',
    displayName = '',
    authors = {'Rafailia Mitraki, ULiège'},
    developers = {''},
    contributors = {''},
    creation_date = '',
    updates = {''},
    versions = {'1.0'},
    confidentiality = {''},
    title = 'Post-combustion carbon capture unit',
    description = [[Post-combustion carbon capture unit via the use of a Polaris membrane and subsequent compression up to 150 bar]],
    notes =  {-- Energy requirements and TEC correlations from:
              --'S.-M. Kim and G. Léonard, “CO2 capture technologies and shortcut cost correlations for different inlet CO2 concentrations
              -- and flow rates,” [Manuscript submitted for review],International Journal of Greenhouse Gas Control, 2024.'
              }
  }



et.inputs = {
  --___________________________________________________________________
  --         to change depending on the flue gas conditions
    massProduct = {unit = 'kg/h', default = 208361}, --mass flowrate of the product whose production emits CO2, TO CHANGE DEPENDING ON THE STUDIED SECTOR !!!
    CO2toProduct = {default = 0.79,unit = 'kg CO2/kg product'},--specific CO2 emission of the studied industrial process (ex: NG-fired lime kiln -> 1.0671 kgCO2/kg lime)
    xCO2 = {default = 0.2,unit = '-'},--molar concentration of CO2 in entering (humid) flue gases (mol%)
    YOH = {default = 8760, unit = 'h/y'},--yearly operating hours

  --___________________________________________________________________

    --correlations OK for 5<= xCO2 <= 70%; 0.035 <= F <=20 kmol/s
    
    --________________________Capture__________________________________
    --correlation parameters for TEC (capture) WITHOUT membrane cost, M€
    a_TEC_pr = {default = 8.6260, unit='-'},
    b_TEC_pr = {default = 4.3250, unit='-'},
    c_TEC_pr = {default = 0.1748, unit='-'},
    m_TEC_pr = {default = 0.7563, unit='-'},
    n_TEC_pr = {default = 0.8376, unit='-'},

    --correlation parameters for cooling (capture), MJ/kg
    a_cool_pr = {default = 14.1100, unit='-'},
    b_cool_pr = {default = -19.1500, unit='-'},
    c_cool_pr = {default = 2.0470, unit='-'},
    m_cool_pr = {default = -1.4190, unit='-'},

    --correlation parameters for electricity (capture), kWh/t
    a_El_pr = {default = 1058.00, unit='-'},
    b_El_pr = {default = -20.38, unit='-'},
    c_El_pr = {default = 160.60, unit='-'},
    m_El_pr = {default = -0.5061, unit='-'},

    --inlet and outlet temperatures for different cooling steps
    T_in_DCC = {default = 170,unit = 'C'},--for Direct Contact Cooler
    T_out_DCC = {default = 38,unit = 'C'},
    T_in_HX1 = {default = 50,unit = 'C'}, --for HX1
    T_out_HX1 = {default = 25,unit = 'C'},
    T_in_MSCa_1 = {default = 184,unit = 'C'}, --for the first multi-stage compressor (stage 1)
    T_out_MSCa_1 = {default = 25,unit = 'C'},
    T_in_MSCa_2 = {default = 83,unit = 'C'}, --for the first multi-stage compressor (stage 2)
    T_out_MSCa_2 = {default = 25,unit = 'C'},
    T_in_MSCa_3 = {default = 46,unit = 'C'}, --for the first multi-stage compressor (stage 3)
    T_out_MSCa_3 = {default = 25,unit = 'C'},
    T_in_HX2 = {default = 33,unit = 'C'}, --for HX2
    T_out_HX2 = {default = 25,unit = 'C'},
    T_in_MSCb_1 = {default = 157,unit = 'C'}, --for the second multi-stage compressor (stage 1)
    T_out_MSCb_1 = {default = 25,unit = 'C'},
    T_in_MSCb_2 = {default = 68,unit = 'C'}, --for the second multi-stage compressor (stage 2)
    T_out_MSCb_2 = {default = 30,unit = 'C'},



    --________________________Compression__________________________________
    SpecPowerCons_compLoop = {default = 0.11185, unit='kWh/kg'}, -- specific power consumption for compression loop
    SpecCWCons_compLoop = {default = 0.659, unit='MJ/kg'}, -- specific cooling duty for compression loop
    --cooling duty for each cooler of the compression loop
    SpecCWCons_compLoop_1 = {default = 0.1134, unit='MJ/kg'},--cooler 1 (17% of total cooling duty)
    SpecCWCons_compLoop_2 = {default = 0.1458, unit='MJ/kg'},--cooler 2 (22% of total cooling duty)
    SpecCWCons_compLoop_3 = {default = 0.3551, unit='MJ/kg'},--cooler 3 (54% of total cooling duty)
    SpecCWCons_compLoop_4 = {default = 0.0447, unit='MJ/kg'},--cooler 4 (7% of total cooling duty)

    --%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    dtmin_2ph={default = 5,unit = 'C'},
    captureEfficiency = {default = 0.9,unit = '-'}, -- capture efficiency 90%
    T_in_CC = {default = 150,unit = 'C'}, --flue gas temperature entering the CC unit

    
    --temperatures in and out of each cooler of the compression loop (from Kim et al.)
    T_in_CL1 = {default = 106,unit = 'C'},--cooler 1
    T_out_CL1 = {default = 28,unit = 'C'},
    T_in_CL2 = {default = 157,unit = 'C'},--cooler 2
    T_out_CL2 = {default = 28,unit = 'C'},
    T_in_CL3 = {default = 169,unit = 'C'},--cooler 3
    T_out_CL3 = {default = 28,unit = 'C'},
    T_in_CL4 = {default = 44,unit = 'C'},--cooler 4
    T_out_CL4 = {default = 30,unit = 'C'},


    --Economics
    i = {default = 0.085,unit = '-'},--discount rate
    n = {default = 30,unit = 'years'},--lifetime

  }

  et.outputs = {
    addCCS_membrane     		  = {unit = '', job = function() if ((addCement * add_CCSCement * add_membrane) ==1) then return 1 else return 0 end end},


    CO2_in_refLOAD = {job = 'massProduct*CO2toProduct', unit='kg/h'},-- real CO2 intake mass flowrate (computed based on the specific CO2 emission of studied sector & corresponding production), to avoid scaling problems for CAPEX computation
    F = {job = 'CO2_in_refLOAD()/(3600*44.01*xCO2)',unit = 'kmol/s'},--total molar flowrate of flue gas entering the CC unit
    YearlyCaptureSize= {job = '((((F()*xCO2)*44.01)*captureEfficiency)/1000000000)*3600*YOH', unit='Mt/y'},-- yearly capture size [Mt/y]
    --CO2_in_refLOAD = {job = '((F*xCO2)*44.01)*3600', unit='kg/h'},-- CO2 intake mass flowrate

    CO2Captured_ref = {job = 'CO2_in_refLOAD()*captureEfficiency', unit='kg/h'},-- CO2 captured by the MEA process
    CO2NetEmission_ref = {job = 'CO2_in_refLOAD()-CO2Captured_ref()', unit='kg/h'},-- CO2 not captured by the MEA process

    --________________________Capture unit________________________
      --COST
      membraneCost_Polaris = {unit = 'M€',job = '(1.4956*(xCO2^(-1.687)))*(YearlyCaptureSize()*10^6)/10^6'},-- cost of Polaris membrane
      TEC_wo_membr = {unit = 'M€',job = 'a_TEC_pr+b_TEC_pr*((xCO2^n_TEC_pr)+c_TEC_pr)*(F()^m_TEC_pr)'},--Total Equipment cost WITHOUT membrane
      TEC_pr = {unit = 'M€',job = 'membraneCost_Polaris()+TEC_wo_membr()'},--Total Equipment cost
      --ELECTRICITY
      SpecPowerCons_pr = {unit = 'kWh/t',job = 'a_El_pr*math.exp(b_El_pr*xCO2)+c_El_pr*math.exp(m_El_pr*xCO2)'},-- specific power consumption in CC
      PowerCons_pr = {unit='kW',job='SpecPowerCons_pr()*CO2Captured_ref()/1000'}, -- power consumption for CC, kW
      --COOLING
      SpecCWCons_pr = {unit = 'MJ/kg',job = 'a_cool_pr*math.exp(b_cool_pr*xCO2)+c_cool_pr*math.exp(m_cool_pr*xCO2)'},-- specific cooling water consumption in CC
      CWCons_pr = {unit='kW',job='SpecCWCons_pr()*1000*CO2Captured_ref()/3600'}, -- cooling duty in CC, kW
      CW_pr_DCC = {unit='kW',job='0.51*CWCons_pr()'}, -- cooling duty for DCC
      CW_pr_HX1 = {unit='kW',job='0.15*CWCons_pr()'}, -- cooling duty for HX1
      CW_pr_MSCa_1 = {unit='kW',job='0.12*CWCons_pr()'}, -- cooling duty for stage 1 of Multi-Stage Compressor 'a'
      CW_pr_MSCa_2 = {unit='kW',job='0.07*CWCons_pr()'}, -- cooling duty for stage 2 of Multi-Stage Compressor 'a'
      CW_pr_MSCa_3 = {unit='kW',job='0.06*CWCons_pr()'}, -- cooling duty for stage 3 of Multi-Stage Compressor 'a'
      CW_pr_HX2 = {unit='kW',job='0.01*CWCons_pr()'}, -- cooling duty for HX2
      CW_pr_MSCb_1 = {unit='kW',job='0.06*CWCons_pr()'}, -- cooling duty for stage 1 of Multi-Stage Compressor 'b'
      CW_pr_MSCb_2 = {unit='kW',job='0.02*CWCons_pr()'}, -- cooling duty for stage 2 of Multi-Stage Compressor 'b'




    --________________________Compression Loop________________________
      TEC_Comp = {unit = 'M€',job = '3.7931*(YearlyCaptureSize()^(-0.513))*YearlyCaptureSize()'},--Total Equipment cost
      --ELECTRICITY
      PowerCons_compLoop = {unit='kW',job='SpecPowerCons_compLoop*CO2Captured_ref()'}, -- power consumption for compression loop, kW
      --COOLING
      CWCons_compLoop1 = {unit='kW',job='SpecCWCons_compLoop_1*CO2Captured_ref()/3.6'}, -- cooling duty for cooler 1
      CWCons_compLoop2 = {unit='kW',job='SpecCWCons_compLoop_2*CO2Captured_ref()/3.6'}, -- cooling duty for cooler 2
      CWCons_compLoop3 = {unit='kW',job='SpecCWCons_compLoop_3*CO2Captured_ref()/3.6'}, -- cooling duty for cooler 3
      CWCons_compLoop4 = {unit='kW',job='SpecCWCons_compLoop_4*CO2Captured_ref()/3.6'}, -- cooling duty for cooler 4


      ElecCons_total = {unit='kW',job='PowerCons_pr()*2.4+PowerCons_compLoop()'}, -- kW
      
    
      ------------------------------
      ------- ECONOMICS ------------
      ------------------------------
      --For membrane
      SF_m = {unit = 'M€',job = '0.058*TEC_pr()'},--supporting facilities
      BEC_m = {unit = 'M€',job = 'TEC_pr()+SF_m()'},--Bare erected cost
      ECM_m = {unit = 'M€',job = '0.096*BEC_m()'},--Engineering and construction management
      EPC_m = {unit = 'M€',job = 'BEC_m()+ECM_m()'},--Engineering procurement cost
      PcC_m = {unit = 'M€',job = '0.35*TEC_pr()'},--Process contingency
      PjC_m = {unit = 'M€',job = '0.25*TEC_pr()'},--project contingency
      TPC_m = {unit = 'M€',job = 'PjC_m()+PcC_m()+EPC_m()'},--total plant cost
      RF_m = {unit = 'M€',job = '0.005*TEC_pr()'},--Royalty fee
      Iv_m = {unit = 'M€',job = '0.017*TPC_m()'},--Inventory
      FC_m = {unit = 'M€',job = '0.027*TPC_m()'},--Financing cost
      OC_m = {unit = 'M€',job = '0.15*TPC_m()'},--owner's cost
      CAPEX_m = {unit = 'M€',job = '(TPC_m()+OC_m()+RF_m()+Iv_m()+FC_m())*1.2'},--20% system contingency for new technology

      --For compression loop
      SF = {unit = 'M€',job = '0.714*TEC_Comp()'},--supporting facilities
      TLC = {unit = 'M€',job = '0.37*(TEC_Comp()+SF())'},--total labor cost
      BEC = {unit = 'M€',job = 'TEC_Comp()+SF()+TLC()'},--Bare erected cost
      ECM = {unit = 'M€',job = '0.1*BEC()'},--Engineering and construction management
      EPC = {unit = 'M€',job = 'BEC()+ECM()'},--Engineering procurement cost
      PjC = {unit = 'M€',job = '0.2*(BEC()+EPC()+0.25*BEC())'},--project contingency
      TPC = {unit = 'M€',job = 'PjC()+EPC()'},--total plant cost
      OC = {unit = 'M€',job = '0.15*TPC()'},--owner's cost
      CAPEX_cl = {unit = 'M€',job = 'TPC()+OC()'},

      CAPEX = {unit = 'M€',job = 'CAPEX_m()+CAPEX_cl()'},
      num = {unit = '-',job = 'i*(1+i)^n'},
      den = {unit = '-',job = '((1+i)^n)-1'},

      AnnualizedCAPEX = {unit = '€/y',job = 'CAPEX()*num()*1000000/den()'},



  }
  
  et:addLayers {CO2_in_flue_gas = {type= 'ResourceBalance', unit = 'kg/h'} }  -- layer of the cement model (CO2 and raw-mill moisture), kept apart from CO2inFlueGas
  et:addLayers {CO2 = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {Elec = {type= 'ResourceBalance', unit = 'kW'} }
  et:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'} }
  et:addLayers {CCS = {type ='HeatCascade', unit ='kW'}}
  et:addLayers {HREC = {type ='HeatCascade', unit ='kW'}}

  et:addUnit('CCSPost_Polaris',{type='Utility', addToProblem='addCCS_membrane', Fmin = 0, Fmax = 100000, Cost1 = 0, Cost2 = 0,Cinv1=0,Cinv2='AnnualizedCAPEX'})
  
  et['CCSPost_Polaris']:addStreams{
    --MASS
    IntakeFlueGasCO2 = rs({'CO2_in_flue_gas', 'in', 'CO2_in_refLOAD'}),
    NetCapturedCO2 = rs({'CO2', 'out', 'CO2Captured_ref'}),
    NetEmissionCO2 = rs({'EnvCO2Em', 'out', 'CO2NetEmission_ref'}),

    --ELECTRICITY
    PowerCCS = rs({'Elec', 'in', 'ElecCons_total'}),--for capture + CO2 compression loop

    --COOLING FOR CAPTURE
    qt_CW_pr_DCC = qt({tin = 'T_in_DCC', hin = 'CW_pr_DCC', tout='T_out_DCC', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for DCC
    qt_CW_pr_HX1 = qt({tin = 'T_in_HX1', hin = 'CW_pr_HX1', tout='T_out_HX1', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for HX1
    qt_CW_pr_MSCa_1 = qt({tin = 'T_in_MSCa_1', hin = 'CW_pr_MSCa_1', tout='T_out_MSCa_1', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for 1st stage of Multi-stage compressor
    qt_CW_pr_MSCa_2 = qt({tin = 'T_in_MSCa_2', hin = 'CW_pr_MSCa_2', tout='T_out_MSCa_2', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for 2nd stage
    qt_CW_pr_MSCa_3 = qt({tin = 'T_in_MSCa_3', hin = 'CW_pr_MSCa_3', tout='T_out_MSCa_3', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for 3rd stage
    qt_CW_pr_HX2 = qt({tin = 'T_in_HX2', hin = 'CW_pr_HX2', tout='T_out_HX2', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for HX2
    qt_CW_pr_MSCb_1 = qt({tin = 'T_in_MSCb_1', hin = 'CW_pr_MSCb_1', tout='T_out_MSCb_1', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for 1st stage of Multi-stage compressor
    qt_CW_pr_MSCb_2 = qt({tin = 'T_in_MSCb_2', hin = 'CW_pr_MSCb_2', tout='T_out_MSCb_2', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for 2nd stage   

    --COOLING FOR COMPRESSION LOOP
    qt_cw_compLoop1 = qt({tin = 'T_in_CL1', hin = 'CWCons_compLoop1', tout='T_out_CL1', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for CO2 compression loop: cooler1
    qt_cw_compLoop2 = qt({tin = 'T_in_CL2', hin = 'CWCons_compLoop2', tout='T_out_CL2', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for CO2 compression loop: cooler2
    qt_cw_compLoop3 = qt({tin = 'T_in_CL3', hin = 'CWCons_compLoop3', tout='T_out_CL3', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for CO2 compression loop: cooler3
    qt_cw_compLoop4 = qt({tin = 'T_in_CL4', hin = 'CWCons_compLoop4', tout='T_out_CL4', hout=0, dtmin='dtmin_2ph', alpha=1, HC = 'HREC' }),--for CO2 compression loop: cooler4

  }

  return et