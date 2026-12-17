local osmose        = require 'osmose'
local ET            = osmose.model 'VPSA_capture'

-------------------------------------------------------------------------------
-- Header
-------------------------------------------------------------------------------
ET.header = {
  name = 'VPSA_capture',
  displayName = 'VPSA',
  authors = {''},
  developers = {''},
  contributors = {''},
  creation_date = '',
  updates = {''},
  versions = {'1.0'},
  confidentiality = {''},
  title = 'Vapor swing absorption CO2 capture',
  description = [[]],
  references = {},
  adaptedwith = {},
  notes =  {}
}
-------------------------------------------------------------------------------

ET.inputs= {
--
add_VPSA              = {default = 0, unit='-'},
--
    co2_removal       = {default = 1000, unit = 'kg/h'}, --
    elec_spec         = {default = 0.145, unit = 'kWh/kgCO2'}, --131-185 kWh/tCO2
    cap_eff           = {default = 0.9, unit = '-'},
    VPSA_cost         = {default = 13.32, unit = 'USD/t'}, --568 kg/s flue gas flow, annualized capital cost of 13.2$/tCO2
    -- VPSA_cost         = {default = 1350, unit = 'USD/kW'}, --568 kg/s flue gas flow, annualized capital cost of 13.2$/tCO2
    Number_year_ws    = {default = 40,      unit = 'year'},
    Interest_rate_ws  = {default = 0.06,    unit = '-'},

  }

ET.outputs ={
  Annuity       = {unit = '-', job = '(Interest_rate_ws*(Interest_rate_ws+1)^Number_year_ws)/((Interest_rate_ws+1)^Number_year_ws-1)'},
  elec_demand   = {job = 'co2_removal*elec_spec', unit ='kW'},
  co2_seq       = {job = 'co2_removal*cap_eff', unit ='kg/h'},
  co2_rel       = {job = 'co2_removal*(1-cap_eff)', unit ='kg/h'},
  VPSA_inv      = {job = 'VPSA_cost*co2_seq()/1000*8760', unit ='-'},
  -- VPSA_inv      = {job = 'VPSA_cost*elec_demand()*Annuity()', unit ='-'},

}
ET:addLayers({CO2inFlueGas = {type = 'ResourceBalance', unit = 'kg/h'}})
ET:addLayers({CO2          = {type = 'ResourceBalance', unit = 'kg/h'}})
ET:addLayers({Elec            = {type = 'ResourceBalance', unit = 'kW'}})
ET:addLayers {EnvCO2Em = {type= 'ResourceBalance', unit = 'kg/h'}}



ET:addUnit('VPSA_capture',{type='Utility', Fmin = 0, Fmax = 1e8, addToProblem = 'add_VPSA', Cinv2='VPSA_inv'})
ET['VPSA_capture']:addStreams({ 
  Electricity   = rs({'Elec', 'in','elec_demand'}),
  CO2           = rs({'CO2inFlueGas', 'in','co2_removal'}),
  cap           = rs({'CO2', 'out','co2_seq'}),
  not_cap       = rs({'EnvCO2Em', 'out','co2_rel'}),

})

return ET

