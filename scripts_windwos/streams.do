#==================================================================
# additional stuff
#==================================================================

add wave -noupdate -color {Indian Red} /tb_top/i_sram_if/TRIAL_ID

#==================================================================
# Add + color a transaction stream only if it exists
#==================================================================

proc maybe_add_and_color_stream {stream_path color_name {label ""}} {

    # Probe existence via -get
    if {[catch {tr color -stream $stream_path -get}]} {
        return
    }

    # Add to wave (optional label)
    if {$label eq ""} {
        add wave -noupdate $stream_path
    } else {
        add wave -noupdate -label $label $stream_path
    }

    # Color the transaction stream
    tr color -stream $stream_path -color $color_name

    echo "INFO: added+colored stream: $stream_path -> $color_name"
}

#==================================================================
# Step 1: run to 22 ns and add SRAM streams
#==================================================================

# run 290 ns
# run 45 us
run 80 ns

# Your SRAM transaction streams (from uvm printstreams)
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_sram_agent/m_driver/sram_write         "light green" "sram_write"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_sram_agent/m_driver/sram_read          "khaki"       "sram_read"

#==================================================================
# additional stuff
#==================================================================

add wave -noupdate -label PASS/FAIL -radixshowbase 0 /uvm_root/uvm_test_top/m_last_trial_result.trial_pass

add wave -noupdate -color {Medium Slate Blue} -label mismatches -subitemconfig {{/uvm_root/uvm_test_top/m_last_trial_result.mismatches[31]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[30]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[29]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[28]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[27]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[26]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[25]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[24]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[23]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[22]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[21]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[20]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[19]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[18]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[17]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[16]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[15]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[14]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[13]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[12]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[11]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[10]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[9]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[8]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[7]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[6]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[5]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[4]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[3]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[2]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[1]} {-color {Medium Slate Blue}} {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[0]} {-color {Medium Slate Blue}}} /uvm_root/uvm_test_top/m_last_trial_result.mismatches

update

#==================================================================
# Step 2: continue running to reach 20 us total, then add the rest
#==================================================================

#run 20 us

maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_ifm          "light blue"  "apb_ifm"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_kernel       "light green" "apb_kernel"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_read         "khaki"       "apb_read"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_rd_mode      "orange"      "apb_rd_mode"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_main_agent/m_monitor/mm_obs           "plum"        "mm_obs"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_reset_agent/reset_driver/reset        "red"         "reset"
maybe_add_and_color_stream /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/invalid_reg      "gray"        "invalid_reg"

#==================================================================
# Update
#==================================================================

wave zoom full
update


