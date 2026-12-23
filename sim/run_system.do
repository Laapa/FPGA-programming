# Запуск: в ModelSim  cd <проект>/sim ;  do run_system.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../rtl/common/shift_reg.v ../rtl/common/watchdog.v \
     ../rtl/spi/spi_tx.v ../rtl/spi/spi_rx.v \
     ../rtl/top/master_top.v ../rtl/top/slave_top.v \
     ../tb/tb_system.v
vsim -voptargs=+acc work.tb_system

add wave -divider "MASTER -> SLAVE"
add wave -label clk            /tb_system/clk
add wave -label run            /tb_system/run
add wave -label stb_1us        /tb_system/u_master/stb
add wave -label CSn_m          /tb_system/m_cs
add wave -label data_m         /tb_system/m_d
add wave -label cmd -radix hexadecimal      /tb_system/cmd
add wave -label slave_rx -radix hexadecimal /tb_system/u_slave/u_rx/rx
add wave -label relay -radix hexadecimal    /tb_system/relay

add wave -divider "SLAVE -> MASTER"
add wave -label slave_stb      /tb_system/u_slave/stb
add wave -label CSn_s          /tb_system/s_cs
add wave -label data_s         /tb_system/s_d
add wave -label inputs -radix hexadecimal   /tb_system/inputs
add wave -label power          /tb_system/power
add wave -label answer -radix hexadecimal   /tb_system/answer

add wave -divider "WATCHDOG (clk10)"
add wave -label clk10          /tb_system/clk10
add wave -label CSn_sync       /tb_system/u_slave/CSn_sync
add wave -label wd_counter -radix unsigned  /tb_system/u_slave/u_wd/counter
add wave -label timeout        /tb_system/u_slave/timeout

add wave -divider "MASTER LINK (clk)"
add wave -label cut            /tb_system/cut
add wave -label m_CSn_sync     /tb_system/u_master/CSn_sync
add wave -label m_kick         /tb_system/u_master/kick
add wave -label m_link_ok      /tb_system/m_link_ok

run -all

# показать начало: первые посылки туда и обратно
wave zoom range 0ns 6us