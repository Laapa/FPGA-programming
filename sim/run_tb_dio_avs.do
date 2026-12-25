# Запуск: в ModelSim  cd <проект>/sim ;  do run_tb_dio_avs.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../rtl/common/shift_reg.v ../rtl/common/watchdog.v \
     ../rtl/spi/spi_tx.v ../rtl/spi/spi_rx.v \
     ../rtl/top/dio.v ../rtl/top/dio_avs.v ../rtl/top/slave_top.v \
     ../tb/tb_dio_avs.v
vsim -voptargs=+acc work.tb_dio_avs
add wave /tb_dio_avs/clk /tb_dio_avs/rst
add wave -divider "AVALON"
add wave -radix unsigned /tb_dio_avs/address
add wave /tb_dio_avs/read
add wave -radix hexadecimal /tb_dio_avs/readdata
add wave -divider "DIO"
add wave -radix hexadecimal /tb_dio_avs/data_o
add wave /tb_dio_avs/link_ok
add wave /tb_dio_avs/rdy
add wave /tb_dio_avs/cut
add wave -divider "SLAVE"
add wave -radix hexadecimal /tb_dio_avs/inputs
add wave /tb_dio_avs/power
add wave -radix hexadecimal /tb_dio_avs/relay
add wave /tb_dio_avs/s_rdy
run -all
wave zoom full
