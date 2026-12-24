# Запуск: в ModelSim  cd <проект>/sim ;  do run_tb_intl_avs.do
quit -sim
vlib work
vlog ../rtl/interlock/intl.v ../rtl/interlock/intl_avs.v ../tb/tb_intl_avs.v
vsim -voptargs=+acc work.tb_intl_avs
add wave /tb_intl_avs/clk /tb_intl_avs/rst
add wave -divider "AVALON"
add wave -radix unsigned /tb_intl_avs/address
add wave /tb_intl_avs/write
add wave -radix hexadecimal /tb_intl_avs/writedata
add wave /tb_intl_avs/read
add wave -radix hexadecimal /tb_intl_avs/readdata
add wave -divider "REGISTERS"
add wave -radix hexadecimal /tb_intl_avs/dut/data_mask
add wave /tb_intl_avs/dut/ctrl_reg
add wave -divider "INTL"
add wave -radix hexadecimal /tb_intl_avs/data_i
add wave /tb_intl_avs/gen_on /tb_intl_avs/link_ok
add wave -radix unsigned /tb_intl_avs/dut/u_intl/state
add wave /tb_intl_avs/rdy
add wave -radix hexadecimal /tb_intl_avs/dut/data_flt
run -all
wave zoom full
