local osmose = require 'osmose'
local et     = osmose.Model 'CCSUnit_ET'

-- =============================================================================
-- METADATA
-- =============================================================================
et.header = {
  name          = '',
  displayName   = '',
  authors       = { 'Rafailia Mitraki, ULiège' },
  developers    = { '' },
  contributors  = { 'Muhammad Salman, ULiège' },
  creation_date = '',
  updates       = { '' },
  versions      = { '1.0' },
  Contact       = { 'salman3692@yahoo.com' },
  title         = 'Post-combustion carbon capture unit',
  description   = [[Post-combustion carbon capture unit via chemical absorption
                    with MEA and subsequent compression up to 150 bar]],
  notes = {
    -- Energy requirements and TEC correlations from:
    -- Kim et al. (2024). Kim, So-mang and Léonard, Grégoire, Co2 Capture Technologies and Shortcut Cost Correlations for Different 
    -- Inlet Co2 Concentrations and Flow Rates. 1. Chemical Absorption. Available at SSRN: https://ssrn.com/abstract=4967576 
    -- or http://dx.doi.org/10.2139/ssrn.4967576
  },
}

-- =============================================================================
-- INPUTS
-- =============================================================================
et.inputs = {

  -- ---------------------------------------------------------------------------
  -- Flue gas operating conditions
  -- ---------------------------------------------------------------------------
  CO2_in_refLOAD    = { default = 17110.4, unit = 'kg/h' },  -- CO2 mass flow rate at inlet
  xCO2              = { default = 0.20,    unit = '-'    },  -- molar CO2 concentration in humid flue gas (mol%)
  YOH               = { default = 8760,    unit = 'h/y'  },  -- yearly operating hours
  fluxysCond        = { default = 1,       unit = '-'    },  -- 1 → compress to 35 bar (Fluxys spec); 0 → compress to 150 bar
  captureEfficiency = { default = 0.9,     unit = '-'    },  -- MEA capture efficiency (90%)
  T_in_MEA          = { default = 150,     unit = 'C'    },  -- flue gas temperature entering the CC unit

  -- ---------------------------------------------------------------------------
  -- Heat exchanger ΔT_min values
  -- ---------------------------------------------------------------------------
  dtmin_gas = { default = 8, unit = 'C' },  -- gas–gas
  dtmin_liq = { default = 5, unit = 'C' },  -- liquid–liquid
  dtmin_2ph = { default = 2, unit = 'C' },  -- two-phase

  steamTemp = { default = 133.5, unit = 'C' },  -- saturation temperature at 3 bar

  -- ---------------------------------------------------------------------------
  -- Compression loop intercooler outlet temperatures
  -- ---------------------------------------------------------------------------
  T_out_CL1 = { default = 28, unit = 'C' },  -- cooler 1
  T_out_CL2 = { default = 28, unit = 'C' },  -- cooler 2
  T_out_CL3 = { default = 28, unit = 'C' },  -- cooler 3

  -- ---------------------------------------------------------------------------
  -- TEC correlation parameters — MEA capture unit (M€)
  -- Source: Kim et al. (2024)
  -- ---------------------------------------------------------------------------
  a_TEC_MEA = { default =  1.756,  unit = '-' },
  b_TEC_MEA = { default = 74.03,   unit = '-' },
  c_TEC_MEA = { default = -0.6319, unit = '-' },
  m_TEC_MEA = { default =  0.8049, unit = '-' },
  n_TEC_MEA = { default =  0.1115, unit = '-' },

  -- ---------------------------------------------------------------------------
  -- Specific cooling water consumption correlation — MEA (MJ/kg CO2)
  -- ---------------------------------------------------------------------------
  a_cool_MEA = { default = 10.04,  unit = '-' },
  b_cool_MEA = { default = -33.73, unit = '-' },
  c_cool_MEA = { default =  2.905, unit = '-' },
  n_cool_MEA = { default =  0.2108,unit = '-' },

  -- ---------------------------------------------------------------------------
  -- Reboiler duty correlation — MEA (MJ/kg CO2)
  -- ---------------------------------------------------------------------------
  a_RD_MEA = { default =  1.4710, unit = '-' },
  b_RD_MEA = { default = -35.83,  unit = '-' },
  c_RD_MEA = { default =  3.56,   unit = '-' },
  n_RD_MEA = { default = -0.0158, unit = '-' },

  -- ---------------------------------------------------------------------------
  -- Specific electricity consumption correlation — MEA (kWh/t CO2)
  -- ---------------------------------------------------------------------------
  a_El_MEA = { default =  10.4200, unit = '-' },
  b_El_MEA = { default = -23.4900, unit = '-' },
  c_El_MEA = { default =   2.1640, unit = '-' },
  n_El_MEA = { default =  -1.2350, unit = '-' },

  -- ---------------------------------------------------------------------------
  -- Economic parameters
  -- ---------------------------------------------------------------------------
  i = { default = 0.06, unit = '-'     },  -- discount rate
  n = { default = 25,   unit = 'years' },  -- plant lifetime
}

-- =============================================================================
-- OUTPUTS
-- =============================================================================
et.outputs = {

  -- ---------------------------------------------------------------------------
  -- Mass balance
  -- ---------------------------------------------------------------------------
  F = {
    unit = 'kmol/s',
    job  = 'CO2_in_refLOAD / (3600 * 44.01 * xCO2)',  -- total molar flue gas flow rate
  },
  YearlyCaptureSize = {
    unit = 'Mt/y',
    job  = '((((F() * xCO2) * 44.01) * captureEfficiency) / 1e9) * 3600 * YOH',
  },
  CO2Captured_ref = {
    unit = 'kg/h',
    job  = 'CO2_in_refLOAD * captureEfficiency',
  },
  CO2NetEmission_ref = {
    unit = 'kg/h',
    job  = 'CO2_in_refLOAD - CO2Captured_ref()',  -- uncaptured CO2
  },

  -- ---------------------------------------------------------------------------
  -- MEA capture unit — energy requirements
  -- ---------------------------------------------------------------------------
  SpecPowerCons = {
    unit = 'kWh/t',
    job  = 'a_El_MEA * math.exp(b_El_MEA * xCO2) + c_El_MEA * math.exp(n_El_MEA * xCO2)',  -- specific electricity consumption
  },
  PowerCons_MEA = {
    unit = 'kW',
    job  = 'SpecPowerCons() * CO2Captured_ref() / 1000',
  },
  SpecSteamCons = {
    unit = 'MJ/kg',
    job  = 'a_RD_MEA * math.exp(b_RD_MEA * xCO2) + c_RD_MEA * math.exp(n_RD_MEA * xCO2)',  -- specific reboiler duty
  },
  SteamCons_MEA = {
    unit = 'kW',
    job  = 'SpecSteamCons() * 1000 * CO2Captured_ref() / 3600',
  },
  SpecCWCons = {
    unit = 'MJ/kg',
    job  = 'a_cool_MEA * math.exp(b_cool_MEA * xCO2) + c_cool_MEA * math.exp(n_cool_MEA * xCO2)',  -- specific cooling water duty
  },
  CWCons_MEA = {
    unit = 'kW',
    job  = 'SpecCWCons() * 1000 * CO2Captured_ref() / 3600',
  },
  TEC_MEA = {
    unit = 'M€',
    job  = 'a_TEC_MEA + b_TEC_MEA * ((xCO2 ^ n_TEC_MEA) + c_TEC_MEA) * F() ^ m_TEC_MEA',  -- total equipment cost (MEA unit)
  },

  -- ---------------------------------------------------------------------------
  -- Compression loop — specific power consumption
  --   fluxysCond = 0 → 150 bar (Kim et al.)
  --   fluxysCond = 1 →  35 bar (Aspen, Fluxys spec)
  -- ---------------------------------------------------------------------------
  SpecPowerCons_compLoop = {
    unit = 'kWh/kg',
    job  = function()
      if fluxysCond == 0 then return 0.08756 end  -- Kim et al.
      if fluxysCond == 1 then return 0.0679  end  -- Aspen model
    end,
  },

  -- ---------------------------------------------------------------------------
  -- Compression loop — intercooler inlet temperatures (°C)
  -- ---------------------------------------------------------------------------
  T_in_CL1 = {
    unit = 'C',
    job  = function()
      if fluxysCond == 0 then return 106   end  -- Kim et al.
      if fluxysCond == 1 then return 141.7 end  -- Aspen model
    end,
  },
  T_in_CL2 = {
    unit = 'C',
    job  = function()
      if fluxysCond == 0 then return 157   end  -- Kim et al.
      if fluxysCond == 1 then return 122.1 end  -- Aspen model
    end,
  },
  T_in_CL3 = {
    unit = 'C',
    job  = function()
      if fluxysCond == 0 then return 169   end  -- Kim et al.
      if fluxysCond == 1 then return 106.1 end  -- Aspen model
    end,
  },
  T_in_CL4 = {
    unit = 'C',
    job  = function()
      if fluxysCond == 0 then return 44 end  -- Kim et al.
      if fluxysCond == 1 then return 28 end  -- no 4th intercooler; already at target temperature
    end,
  },

  -- ---------------------------------------------------------------------------
  -- Compression loop — cooler 4 outlet temperature
  -- ---------------------------------------------------------------------------
  T_out_CL4 = {
    unit = 'C',
    job  = function()
      if fluxysCond == 0 then return 30 end  -- Kim et al.
      if fluxysCond == 1 then return 28 end  -- no 4th intercooler; already at target temperature
    end,
  },

  -- ---------------------------------------------------------------------------
  -- Compression loop — specific cooling duties per intercooler (kWh/kg CO2)
  -- ---------------------------------------------------------------------------
  SpecCWCons_compLoop_1 = {
    unit = 'kWh/kg',
    job  = function()
      if fluxysCond == 0 then return 0.0284 end  -- Kim et al.
      if fluxysCond == 1 then return 0.0398 end  -- Aspen model
    end,
  },
  SpecCWCons_compLoop_2 = {
    unit = 'kWh/kg',
    job  = function()
      if fluxysCond == 0 then return 0.0365 end  -- Kim et al.
      if fluxysCond == 1 then return 0.0256 end  -- Aspen model
    end,
  },
  SpecCWCons_compLoop_3 = {
    unit = 'kWh/kg',
    job  = function()
      if fluxysCond == 0 then return 0.0889 end  -- Kim et al.
      if fluxysCond == 1 then return 0.0226 end  -- Aspen model
    end,
  },
  SpecCWCons_compLoop_4 = {
    unit = 'kWh/kg',
    job  = function()
      if fluxysCond == 0 then return 0.0112 end  -- Kim et al.
      if fluxysCond == 1 then return 0      end  -- no 4th intercooler in Fluxys train
    end,
  },

  -- ---------------------------------------------------------------------------
  -- Compression loop — total power and cooling duties
  -- ---------------------------------------------------------------------------
  TEC_Comp = {
    unit = 'M€',
    job  = '3.5094 * (YearlyCaptureSize() ^ (-0.503)) * YearlyCaptureSize()',  -- total equipment cost (compression)
  },
  PowerCons_compLoop = { unit = 'kW', job = 'SpecPowerCons_compLoop()  * CO2Captured_ref()' },
  CWCons_compLoop1   = { unit = 'kW', job = 'SpecCWCons_compLoop_1()   * CO2Captured_ref()' },
  CWCons_compLoop2   = { unit = 'kW', job = 'SpecCWCons_compLoop_2()   * CO2Captured_ref()' },
  CWCons_compLoop3   = { unit = 'kW', job = 'SpecCWCons_compLoop_3()   * CO2Captured_ref()' },
  CWCons_compLoop4   = { unit = 'kW', job = 'SpecCWCons_compLoop_4()   * CO2Captured_ref()' },
  ElecCons_total     = { unit = 'kW', job = 'PowerCons_MEA() + PowerCons_compLoop()' },

  -- ---------------------------------------------------------------------------
  -- Economics (CAPEX build-up following NETL methodology)
  -- ---------------------------------------------------------------------------
  TEC             = { unit = 'M€', job = 'TEC_MEA() + TEC_Comp()'                                      },  -- total equipment cost
  SF              = { unit = 'M€', job = '0.714 * TEC()'                                                },  -- supporting facilities
  TLC             = { unit = 'M€', job = '0.37  * (TEC() + SF())'                                       },  -- total labour cost
  BEC             = { unit = 'M€', job = 'TEC() + SF() + TLC()'                                         },  -- bare erected cost
  ECM             = { unit = 'M€', job = '0.1   * BEC()'                                                },  -- engineering & construction management
  EPC             = { unit = 'M€', job = 'BEC() + ECM()'                                                },  -- engineering procurement cost
  PcC             = { unit = 'M€', job = '0.25  * EPC()'                                                },  -- process contingency
  PjC             = { unit = 'M€', job = '0.2   * (BEC() + EPC() + 0.25 * BEC())'                      },  -- project contingency
  costMEA         = { unit = 'M€', job = '1.02  * (YearlyCaptureSize() / 0.7) ^ 0.6'                   },  -- initial MEA solvent cost
  TPC             = { unit = 'M€', job = 'PjC() + PcC() + EPC() + costMEA()'                           },  -- total plant cost
  OC              = { unit = 'M€', job = '0.15  * TPC()'                                                },  -- owner's cost
  CAPEX           = { unit = 'M€', job = 'TPC() + OC()'                                                 },

  -- Annualisation factors
  num             = { unit = '-',   job = 'i * (1 + i) ^ n'      },  -- annuity numerator
  den             = { unit = '-',   job = '((1 + i) ^ n) - 1'    },  -- annuity denominator
  AnnualizedCAPEX = { unit = '€/y', job = 'CAPEX() * num() * 1e6 / den()' },
}

-- =============================================================================
-- RESOURCE / ENERGY LAYERS
-- =============================================================================
et:addLayers { CO2inFlueGas = { type = 'ResourceBalance', unit = 'kg/h' } }  -- CO2 in the flue gas of the emitting process
et:addLayers { CO2         = { type = 'ResourceBalance', unit = 'kg/h' } }
et:addLayers { Elec        = { type = 'ResourceBalance', unit = 'kW'   } }
et:addLayers { EnvCO2Em    = { type = 'ResourceBalance', unit = 'kg/h' } }
et:addLayers { CCS         = { type = 'HeatCascade',     unit = 'kW'   } }
et:addLayers { CCS_cool    = { type = 'HeatCascade',     unit = 'kW'   } }
et:addLayers { HREC        = { type = 'HeatCascade',     unit = 'kW'   } }

-- =============================================================================
-- UNIT DEFINITION
-- =============================================================================
et:addUnit('CCSPost', {
  type         = 'Utility',
  addToProblem = 'add_CCS',
  Fmin  = 0,  Fmax  = 1,
  Cost1 = 0,  Cost2 = 0,
  Cinv1 = 0,  Cinv2 = 'AnnualizedCAPEX',
})

-- =============================================================================
-- STREAM DEFINITIONS
-- =============================================================================
et['CCSPost']:addStreams {

  -- Mass streams (resource balances)
  IntakeFlueGasCO2 = rs({ 'CO2inFlueGas', 'in',  'CO2_in_refLOAD'       }),
  NetCapturedCO2   = rs({ 'CO2',        'out', 'CO2Captured_ref'      }),
  NetEmissionCO2   = rs({ 'EnvCO2Em',   'out', 'CO2NetEmission_ref'   }),

  -- Electricity (MEA capture + compression loop)
  PowerCCS = rs({ 'Elec', 'in', 'ElecCons_total' }),

  -- Heat demand: reboiler steam supply (two-phase, HREC cascade)
  qt_steam_ccs = qt({
    tin  = 'steamTemp', hin  = 0,
    tout = 'steamTemp', hout = 'SteamCons_MEA',
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),

  -- Cooling: MEA absorber (flue gas inlet → first compressor inlet)
  qt_cw_ccs = qt({
    tin  = 'T_in_MEA',  hin  = 'CWCons_MEA',
    tout = 'T_in_CL1',  hout = 0,
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),

  -- Cooling: compression loop intercoolers 1–4
  qt_cw_compLoop1 = qt({
    tin  = 'T_in_CL1',        hin  = 'CWCons_compLoop1',
    tout = 'T_out_CL1',       hout = 0,
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),
  qt_cw_compLoop2 = qt({
    tin  = 'T_in_CL2',        hin  = 'CWCons_compLoop2',
    tout = 'T_out_CL2',       hout = 0,
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),
  qt_cw_compLoop3 = qt({
    tin  = 'T_in_CL3',        hin  = 'CWCons_compLoop3',
    tout = 'T_out_CL3',       hout = 0,
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),
  qt_cw_compLoop4 = qt({
    tin  = 'T_in_CL4',        hin  = 'CWCons_compLoop4',
    tout = 'T_out_CL4',       hout = 0,
    dtmin = 'dtmin_2ph', alpha = 1, HC = 'HREC',
  }),
}

return et