# Запуск: в ModelSim  cd <проект>/sim ;  do run_master_top.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../rtl/common/shift_reg.v ../rtl/spi/spi_tx.v ../rtl/spi/spi_rx.v ../rtl/top/master_top.v ../tb/tb_master_top.v
vsim -voptargs=+acc work.tb_master_top
add wave -r /tb_master_top/*
run -all
wave zoom full
