# Запуск: в ModelSim  cd <проект>/sim ;  do run_dio.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../rtl/common/shift_reg.v ../rtl/common/watchdog.v \
     ../rtl/spi/spi_tx.v ../rtl/spi/spi_rx.v ../rtl/top/dio.v ../tb/tb_dio.v
vsim -voptargs=+acc work.tb_dio
add wave -r /tb_dio/*
run -all
wave zoom full
