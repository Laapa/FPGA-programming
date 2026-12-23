# Запуск: в ModelSim  cd <проект>/sim ;  do run_spi_tx.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../rtl/common/shift_reg.v ../rtl/spi/spi_tx.v ../rtl/spi/spi_rx.v ../tb/tb_spi_tx.v
vsim -voptargs=+acc work.tb_spi_tx
add wave -r /tb_spi_tx/*
run -all
wave zoom full
