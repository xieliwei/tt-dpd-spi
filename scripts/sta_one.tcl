# One-corner post-route STA. Env: CORNER, RC (nom|min|max), LIB (tt|ss|ff), PERIOD.
set period $::env(PERIOD)
set corner $::env(CORNER)
set rc $::env(RC)
set pv $::env(LIB)
set root /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
set pdk /home/xieliwei/.ciel/ciel/gf180mcu/versions/54435919abffb937387ec956209f9cf5fd2dfbee/gf180mcuD/libs.ref/gf180mcu_fd_sc_mcu7t5v0
set nl $root/src/runs/signoff_place20/52-openroad-fillinsertion/tt_um_xieliwei_microdpd.nl.v
set spef $root/src/runs/signoff_place20/54-openroad-rcx/$rc/tt_um_xieliwei_microdpd.$rc.spef
if {$pv eq "tt"} {
  set lib $pdk/lib/gf180mcu_fd_sc_mcu7t5v0__tt_025C_3v30.lib
} elseif {$pv eq "ss"} {
  set lib $pdk/lib/gf180mcu_fd_sc_mcu7t5v0__ss_125C_3v00.lib
} else {
  set lib $pdk/lib/gf180mcu_fd_sc_mcu7t5v0__ff_n40C_3v60.lib
}
set ::env(CLOCK_PERIOD) $period
set ::env(CLOCK_PORT) clk
set ::env(IO_DELAY_CONSTRAINT) 20.0
set ::env(MAX_FANOUT_CONSTRAINT) 10
set ::env(MAX_TRANSITION_CONSTRAINT) 3.0
set ::env(MAX_CAPACITANCE_CONSTRAINT) 0.2
set ::env(CLOCK_UNCERTAINTY_CONSTRAINT) 0.25
set ::env(CLOCK_TRANSITION_CONSTRAINT) 0.15
set ::env(TIME_DERATING_CONSTRAINT) 5.0
set ::env(OUTPUT_CAP_LOAD) 72.91
set ::env(SYNTH_DRIVING_CELL) gf180mcu_fd_sc_mcu7t5v0__inv_1/ZN
set ::env(SYNTH_CLK_DRIVING_CELL) gf180mcu_fd_sc_mcu7t5v0__inv_4/ZN
puts "CORNER_BEGIN $corner period $period"
set tlef $pdk/techlef/gf180mcu_fd_sc_mcu7t5v0__${rc}.tlef
read_lef $tlef
read_lef $pdk/lef/gf180mcu_fd_sc_mcu7t5v0.lef
define_corners ${corner}
read_liberty -corner $corner $lib
read_verilog $nl
link_design tt_um_xieliwei_microdpd
read_sdc $root/src/timing.sdc
read_spef -corner $corner $spef
set setup [worst_slack -max]
set hold [worst_slack -min]
puts "CORNER_RESULT $corner setup $setup hold $hold"
