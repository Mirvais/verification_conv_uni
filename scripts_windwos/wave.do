onerror {resume}
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[7:0]} PW_ind_0
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[15:8]} PW_ind_1
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[23:16]} PW_ind_2
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[31:24]} PW_ind_3
quietly virtual function -install /tb_top/dut -env /tb_top/dut { &{/tb_top/dut/PRDATA[31], /tb_top/dut/PRDATA[30], /tb_top/dut/PRDATA[29], /tb_top/dut/PRDATA[28], /tb_top/dut/PRDATA[27], /tb_top/dut/PRDATA[26], /tb_top/dut/PRDATA[25], /tb_top/dut/PRDATA[24], /tb_top/dut/PRDATA[23], /tb_top/dut/PRDATA[22], /tb_top/dut/PRDATA[21], /tb_top/dut/PRDATA[20], /tb_top/dut/PRDATA[19], /tb_top/dut/PRDATA[18], /tb_top/dut/PRDATA[17], /tb_top/dut/PRDATA[16] }} top_bits
quietly virtual function -install /tb_top/dut -env /tb_top/dut { &{/tb_top/dut/PRDATA[15], /tb_top/dut/PRDATA[14], /tb_top/dut/PRDATA[13], /tb_top/dut/PRDATA[12], /tb_top/dut/PRDATA[11], /tb_top/dut/PRDATA[10], /tb_top/dut/PRDATA[9], /tb_top/dut/PRDATA[8], /tb_top/dut/PRDATA[7], /tb_top/dut/PRDATA[6], /tb_top/dut/PRDATA[5], /tb_top/dut/PRDATA[4], /tb_top/dut/PRDATA[3], /tb_top/dut/PRDATA[2], /tb_top/dut/PRDATA[1], /tb_top/dut/PRDATA[0] }} bot_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/D[31:16]} sram_top_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/D[15:0]} sram_bot_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q[31:16]} Q_top_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q[15:0]} Q_bot_bits
quietly WaveActivateNextPane {} 0
add wave -noupdate -color {Indian Red} /tb_top/i_sram_if/TRIAL_ID
add wave -noupdate /tb_top/i_sram_if/TRIAL_START
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {display {15395699 ps} 1 default {Cadet Blue}} {{Cursor 3} {41845000 ps} 1} {{Cursor 3} {402718 ps} 0}
quietly wave cursor active 3
configure wave -namecolwidth 228
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 1
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {1517250 ps}
