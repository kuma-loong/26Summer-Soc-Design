proc fail {message} {
    puts stderr "ERROR: $message"
    exit 1
}

if {$argc < 1} {
    fail "usage: check-project.tcl <project.xpr>"
}

set project_file [file normalize [lindex $argv 0]]
if {![file exists $project_file]} {
    fail "project does not exist: $project_file"
}

if {[catch {open_project $project_file} error_message]} {
    fail "cannot open project: $error_message"
}

puts "PROJECT=[get_property NAME [current_project]]"
puts "PART=[get_property PART [current_project]]"
puts "SOURCES_TOP=[get_property TOP [get_filesets sources_1]]"
puts "SIM_TOP=[get_property TOP [get_filesets sim_1]]"

if {[catch {update_compile_order -fileset sources_1} error_message]} {
    fail "source compile-order check failed: $error_message"
}
if {[catch {update_compile_order -fileset sim_1} error_message]} {
    fail "simulation compile-order check failed: $error_message"
}

set missing_files {}
foreach source [get_files -quiet] {
    set source_path [get_property NAME $source]
    if {$source_path ne "" && ![file exists $source_path]} {
        lappend missing_files $source_path
    }
}
if {[llength $missing_files] > 0} {
    foreach source_path $missing_files {
        puts stderr "MISSING: $source_path"
    }
    fail "project contains [llength $missing_files] missing file(s)"
}

foreach ip [get_ips -quiet] {
    puts "IP=[get_property NAME $ip] LOCKED=[get_property IS_LOCKED $ip]"
}

puts "CHECK_RESULT=PASS"
close_project
exit 0

