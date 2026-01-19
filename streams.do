#==================================================================
# Additional stuff
#==================================================================

onerror {resume}

# Add only if it exists (avoid "No object found")
if {![catch {examine /tb_top/i_sram_if/TRIAL_ID}]} {
    add wave -noupdate -color {Indian Red} /tb_top/i_sram_if/TRIAL_ID
}

#==================================================================
# Add a RECORDED transaction stream only if it exists
#   - On this lab setup, recorded streams are added via:
#       add wave -position end sim/:uvm_root:...
#   - Do NOT use "uvm printstreams" or "tr color" probing (not enabled here)
#==================================================================

proc maybe_add_recorded_stream {colon_path {label ""}} {

    # Recorded streams live under sim/:... (colon-separated)
    set sim_path "sim/:$colon_path"

    # Existence probe: try to add it quietly; if it fails, just return
    if {$label eq ""} {
        if {[catch {add wave -noupdate -position end $sim_path}]} {
            return
        }
    } else {
        if {[catch {add wave -noupdate -position end -label $label $sim_path}]} {
            return
        }
    }

    puts "INFO: added recorded stream: $sim_path"
}

# Helper: convert /uvm_root/... to uvm_root:... for sim/: paths
proc slash_to_colon {slash_path} {
    set p [string trimleft $slash_path "/"]
    return [string map {/ :} $p]
}

#==================================================================
# Step 1: run a bit and add SRAM streams
#==================================================================

run 80 ns

# Your SRAM recorded streams (use slash paths here; we convert)
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_sram_agent/m_driver/sram_write] sram_write
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_sram_agent/m_driver/sram_read]  sram_read

#==================================================================
# Additional stuff
#==================================================================

if {![catch {examine /uvm_root/uvm_test_top/m_last_trial_result.trial_pass}]} {
    add wave -noupdate -label PASS/FAIL -radixshowbase 0 /uvm_root/uvm_test_top/m_last_trial_result.trial_pass
}

if {![catch {examine /uvm_root/uvm_test_top/m_last_trial_result.mismatches}]} {
    add wave -noupdate \
        -color {Medium Slate Blue} \
        -label mismatches \
        -subitemconfig { \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[31]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[30]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[29]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[28]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[27]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[26]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[25]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[24]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[23]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[22]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[21]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[20]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[19]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[18]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[17]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[16]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[15]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[14]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[13]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[12]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[11]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[10]} {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[9]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[8]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[7]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[6]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[5]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[4]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[3]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[2]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[1]}  {-color {Medium Slate Blue}} \
            {/uvm_root/uvm_test_top/m_last_trial_result.mismatches[0]}  {-color {Medium Slate Blue}} \
        } \
        /uvm_root/uvm_test_top/m_last_trial_result.mismatches
}

update

#==================================================================
# Step 2: continue running to reach a point where streams exist, then add the rest
#==================================================================

run 20 us

# Add the rest (recorded streams)
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_ifm]     apb_ifm
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_kernel]  apb_kernel
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_read]    apb_read
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/apb_rd_mode] apb_rd_mode
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_main_agent/m_monitor/mm_obs]      mm_obs
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_reset_agent/reset_driver/reset]   reset
maybe_add_recorded_stream [slash_to_colon /uvm_root/uvm_test_top/m_tb_env/m_apb_agent/apb_driver/invalid_reg] invalid_reg

#==================================================================
# Update
#==================================================================

wave zoom full
update
